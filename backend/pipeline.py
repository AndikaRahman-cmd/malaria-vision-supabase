import base64
from typing import Any, cast

import cv2
import numpy as np
from scipy import ndimage as ndi
from scipy.stats import skew
from skimage.feature import graycomatrix, graycoprops, local_binary_pattern

GLCM_PROPS = ['contrast', 'dissimilarity', 'homogeneity', 'energy', 'correlation', 'ASM']
GLCM_DIST = [1, 2]
GLCM_ANGLES = [0, np.pi / 4, np.pi / 2, 3 * np.pi / 4]


def preprocess(bgr: np.ndarray, img_size: int = 128):
    """Resize seragam 128x128 + CIE L*a*b* + CLAHE khusus pada kanal L*."""
    img = cv2.resize(bgr, (img_size, img_size), interpolation=cv2.INTER_AREA)
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB)
    L, a, b = cv2.split(lab)
    L = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8)).apply(L)
    lab = cv2.merge([L, a, b])
    img = cv2.cvtColor(lab, cv2.COLOR_LAB2BGR)
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    return img, lab, gray


def morph_clean(mask: np.ndarray, min_object_size: int = 150) -> np.ndarray:
    """Opening (elips 3x3) -> Closing (elips 5x5) -> Fill Holes -> Largest CC."""
    k3 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
    k5 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
    m = cv2.morphologyEx(mask, cv2.MORPH_OPEN, k3)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, k5)
    m = np.asarray(ndi.binary_fill_holes(m > 0), dtype=np.uint8) * 255
    n, lbl, stats, _ = cv2.connectedComponentsWithStats(m, connectivity=8)
    if n <= 1:
        return np.zeros_like(m)
    areas = stats[1:, cv2.CC_STAT_AREA]
    if areas.max() < min_object_size:
        return np.zeros_like(m)
    return (lbl == 1 + np.argmax(areas)).astype(np.uint8) * 255


def segment_p1(
    lab: np.ndarray,
    gray: np.ndarray,
    seed: int = 42,
    min_object_size: int = 150,
    min_mask_ratio: float = 0.05,
):
    """Metode usulan P1: K-Means (k=3) pada CIE L*a*b* + pembersihan morfologi."""
    full = np.full(gray.shape, 255, np.uint8)
    Z = lab.reshape(-1, 3).astype(np.float32)
    cv2.setRNGSeed(seed)
    crit = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 20, 1.0)
    _, lbl, centers = cv2.kmeans(
        Z, 3, cast(Any, None), crit, 3, cv2.KMEANS_PP_CENTERS
    )
    bg = int(np.argmin(centers[:, 0]))
    m = (lbl.reshape(gray.shape) != bg).astype(np.uint8) * 255
    m = morph_clean(m, min_object_size=min_object_size)
    if (m > 0).mean() < min_mask_ratio:
        return full, True
    return m, False


def extract_features(
    img: np.ndarray,
    lab: np.ndarray,
    gray: np.ndarray,
    mask: np.ndarray,
    img_size: int = 128,
    glcm_levels: int = 32,
) -> dict:
    """Ekstraksi 46 fitur handcrafted (6 Bentuk + 18 Warna RGB/Lab + 12 GLCM + 10 LBP)."""
    f = {}
    inside = mask > 0
    cnts, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    if cnts:
        c = max(cnts, key=cv2.contourArea)
        perim = cv2.arcLength(c, True)
        hull_area = cv2.contourArea(cv2.convexHull(c))
        _, _, w, h = cv2.boundingRect(c)
    else:
        perim, hull_area, w, h = 0.0, 0.0, img_size, img_size

    area = float(inside.sum())
    f.update(
        shape_area=area,
        shape_perimeter=perim,
        shape_circularity=4.0 * np.pi * area / (perim ** 2 + 1e-9),
        shape_area_ratio=area / mask.size,
        shape_solidity=area / (hull_area + 1e-9),
        shape_aspect_ratio=w / (h + 1e-9),
    )

    rgb = img[..., ::-1]
    for name, arr in [
        ('R', rgb[..., 0]), ('G', rgb[..., 1]), ('B', rgb[..., 2]),
        ('L', lab[..., 0]), ('a', lab[..., 1]), ('b', lab[..., 2]),
    ]:
        v = arr[inside].astype(np.float64)
        f[f'color_{name}_mean'] = float(v.mean())
        f[f'color_{name}_std'] = float(v.std())
        f[f'color_{name}_skew'] = float(np.nan_to_num(skew(v)))

    q = (gray.astype(np.int32) * glcm_levels // 256 + 1).astype(np.uint8)
    q[~inside] = 0
    P = graycomatrix(
        q,
        distances=GLCM_DIST,
        angles=GLCM_ANGLES,
        levels=glcm_levels + 1,
        symmetric=True,
    )
    P = P[1:, 1:].astype(np.float64)
    for prop in GLCM_PROPS:
        vals = np.nan_to_num(graycoprops(P, prop)).mean(axis=1)
        for d, v in zip(GLCM_DIST, vals):
            f[f'glcm_{prop}_d{d}'] = float(v)

    lbp = local_binary_pattern(gray, P=8, R=1, method='uniform')
    hist, _ = np.histogram(lbp[inside], bins=np.arange(11), density=True)
    for i, v in enumerate(hist):
        f[f'lbp_{i}'] = float(np.nan_to_num(v))
    return f


def _encode_png_b64(img_arr: np.ndarray) -> str:
    ok, buf = cv2.imencode('.png', img_arr)
    if not ok:
        return ''
    return 'data:image/png;base64,' + base64.b64encode(buf.tobytes()).decode('ascii')


def make_visual_overlays(img_bgr: np.ndarray, mask_p1: np.ndarray) -> dict:
    """Membuat visualisasi base64 opsional: citra CLAHE, mask biner P1, & overlay kontur hijau."""
    overlay = img_bgr.copy()
    cnts, _ = cv2.findContours(mask_p1, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    cv2.drawContours(overlay, cnts, -1, (0, 255, 0), 1)
    return {
        'preprocessed_clahe_png': _encode_png_b64(img_bgr),
        'mask_p1_png': _encode_png_b64(mask_p1),
        'contour_overlay_png': _encode_png_b64(overlay),
    }
