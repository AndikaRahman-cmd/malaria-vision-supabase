import math
import time
from pathlib import Path
from typing import Any

import cv2
import joblib
import numpy as np
import sklearn
from fastapi import FastAPI, File, HTTPException, Query, UploadFile
from fastapi.middleware.cors import CORSMiddleware

try:
    from backend.pipeline import (
        extract_features,
        make_visual_overlays,
        preprocess,
        segment_p1,
        validate_malaria_cell_image,
    )
except ImportError:
    from pipeline import (
        extract_features,
        make_visual_overlays,
        preprocess,
        segment_p1,
        validate_malaria_cell_image,
    )

MODEL_PATH = Path(__file__).parent / 'malaria_p1_svm.joblib'
if not MODEL_PATH.exists():
    raise RuntimeError(
        f'File model tidak ditemukan di: {MODEL_PATH}\n'
        'Salin file malaria_p1_svm.joblib hasil pelatihan ke folder backend/ terlebih dahulu.'
    )

BUNDLE = joblib.load(MODEL_PATH)
MODEL = BUNDLE['model']
FEATURE_COLS = BUNDLE['feature_cols']
CLASSES = BUNDLE['classes']
IMG_SIZE = BUNDLE.get('img_size', 128)
SEED = BUNDLE.get('seed', 42)
GLCM_LEVELS = BUNDLE.get('glcm_levels', 32)
MIN_OBJECT_SIZE = BUNDLE.get('min_object_size', 150)
MIN_MASK_RATIO = BUNDLE.get('min_mask_ratio', 0.05)

DISCLAIMER = (
    'Sistem klasifikasi citra berbantuan komputer untuk riset dan pembelajaran '
    'pengolahan citra. Bukan alat diagnosis klinis dan tidak menggantikan tenaga medis.'
)

app = FastAPI(
    title='API Klasifikasi Citra Sel Malaria - P1 + SVM (Kelompok 4)',
    description=(
        'Pipeline Pengolahan Citra Klasik: Resize 128x128 + CIE L*a*b* CLAHE -> '
        'Segmentasi P1 (K-Means k=3 + Morfologi) -> 46 Fitur Handcrafted -> SVM.'
    ),
    version='1.0.0',
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=['*'],
    allow_methods=['*'],
    allow_headers=['*'],
)


def confidence_label(score: float) -> str:
    mag = abs(score)
    if mag < 0.35:
        return 'Rendah (dekat batas margin SVM)'
    if mag < 1.5:
        return 'Sedang'
    return 'Tinggi'


def confidence_percent(score: float) -> float:
    """Konversi jarak margin decision_function SVM ke skala 50.0-99.9% (sigmoid)."""
    mag = min(abs(score), 20.0)
    pct = (1.0 / (1.0 + math.exp(-mag))) * 100.0
    return round(max(50.0, min(99.9, pct)), 2)


def compute_svm_xai(
    feats: dict,
    z_scores: np.ndarray | None,
    top_k: int = 5,
) -> list[dict[str, Any]]:
    """
    Hitung kontribusi eksak per fitur (w_i * z_i) dari bobot Linear SVM (coef_)
    untuk Explainable AI (XAI) yang autentik secara matematis.
    """
    clf = getattr(MODEL, 'named_steps', {}).get('clf')
    if clf is None or not hasattr(clf, 'coef_') or z_scores is None:
        return []

    weights = np.asarray(clf.coef_, dtype=np.float64).ravel()
    if weights.size != len(FEATURE_COLS) or z_scores.size != len(FEATURE_COLS):
        return []

    contribs = weights * z_scores.astype(np.float64)
    ranked_idx = np.argsort(np.abs(contribs))[::-1][:top_k]

    items: list[dict[str, Any]] = []
    for idx in ranked_idx:
        col = FEATURE_COLS[int(idx)]
        w_val = float(weights[int(idx)])
        z_val = float(z_scores[int(idx)])
        c_val = float(contribs[int(idx)])
        items.append(
            {
                'feature': col,
                'raw_value': round(float(feats[col]), 4),
                'z_score': round(z_val, 3),
                'svm_weight': round(w_val, 4),
                'contribution': round(c_val, 4),
                'direction': CLASSES[1] if c_val >= 0 else CLASSES[0],
            }
        )
    return items


def build_feature_groups(feats: dict) -> dict:
    """Kelompokkan 46 fitur handcrafted untuk konsumsi UI peneliti & riwayat."""
    shape = {
        'area': round(feats['shape_area'], 2),
        'perimeter': round(feats['shape_perimeter'], 2),
        'circularity': round(feats['shape_circularity'], 4),
        'area_ratio': round(feats['shape_area_ratio'], 4),
        'solidity': round(feats['shape_solidity'], 4),
        'aspect_ratio': round(feats['shape_aspect_ratio'], 4),
    }

    # Nilai standar CIE Lab (L*: 0-100, a*/b*: -128..127) + 18 fitur mentah RGB/Lab
    color = {
        'mean_l': round(feats['color_L_mean'] * 100.0 / 255.0, 2),
        'std_l': round(feats['color_L_std'] * 100.0 / 255.0, 2),
        'mean_a': round(feats['color_a_mean'] - 128.0, 2),
        'mean_b_ch': round(feats['color_b_mean'] - 128.0, 2),
    }
    for key in FEATURE_COLS:
        if key.startswith('color_'):
            color[key] = round(feats[key], 4)

    lbp_vals = [feats[f'lbp_{i}'] for i in range(10) if f'lbp_{i}' in feats]
    lbp_energy = sum(v * v for v in lbp_vals)
    texture = {
        'glcm_contrast': round(feats.get('glcm_contrast_d1', 0.0), 4),
        'glcm_homogeneity': round(feats.get('glcm_homogeneity_d1', 0.0), 4),
        'glcm_energy': round(feats.get('glcm_energy_d1', 0.0), 4),
        'lbp_energy': round(lbp_energy, 4),
    }
    for key in FEATURE_COLS:
        if key.startswith('glcm_') or key.startswith('lbp_'):
            texture[key] = round(feats[key], 4)

    return {
        'shape': shape,
        'color': color,
        'texture': texture,
    }


@app.get('/')
def root():
    return {
        'service': 'API Klasifikasi Citra Sel Malaria (P1 + SVM)',
        'docs_url': '/docs',
        'health_url': '/health',
        'predict_endpoint': 'POST /predict',
    }


@app.get('/health')
def health():
    return {
        'status': 'ok',
        'pipeline': 'P1 (K-Means CIE Lab + Morfologi) + SVM',
        'n_features': len(FEATURE_COLS),
        'classes': CLASSES,
        'best_params': BUNDLE.get('best_params', {}),
        'trained_versions': BUNDLE.get('versions', {}),
        'runtime_sklearn_version': sklearn.__version__,
    }


@app.post('/predict')
async def predict(
    file: UploadFile = File(..., description='Citra sel malaria (PNG/JPG)'),
    include_visual: bool = Query(
        False,
        description='Set true jika ingin menyertakan citra CLAHE, mask P1, dan kontur dalam format Base64 PNG.',
    ),
):
    raw = await file.read()
    bgr = cv2.imdecode(np.frombuffer(raw, dtype=np.uint8), cv2.IMREAD_COLOR)
    if bgr is None:
        raise HTTPException(status_code=400, detail='File bukan citra PNG/JPG yang valid.')

    t0 = time.perf_counter()
    img, lab, gray = preprocess(bgr, img_size=IMG_SIZE)
    t_prep = time.perf_counter()

    mask, seg_failed = segment_p1(
        lab,
        gray,
        seed=SEED,
        min_object_size=MIN_OBJECT_SIZE,
        min_mask_ratio=MIN_MASK_RATIO,
    )
    t_seg = time.perf_counter()

    feats = extract_features(
        img, lab, gray, mask, img_size=IMG_SIZE, glcm_levels=GLCM_LEVELS
    )
    t_feat = time.perf_counter()

    X = np.array([[feats[c] for c in FEATURE_COLS]], dtype=np.float64)
    scaler = getattr(MODEL, 'named_steps', {}).get('scaler')
    z_scores = scaler.transform(X)[0] if scaler is not None else None

    is_valid_cell, reject_reason, validation_info = validate_malaria_cell_image(
        bgr=bgr,
        mask=mask,
        seg_failed=seg_failed,
        feats=feats,
        z_scores=z_scores,
        img_size=IMG_SIZE,
    )
    if not is_valid_cell:
        raise HTTPException(
            status_code=422,
            detail={
                'code': 'INVALID_MALARIA_IMAGE',
                'message': reject_reason,
                'validation': validation_info,
            },
        )

    pred_id = int(MODEL.predict(X)[0])
    score = float(MODEL.decision_function(X)[0])
    xai_top_features = compute_svm_xai(feats, z_scores, top_k=5)
    t_infer = time.perf_counter()

    prep_ms = round((t_prep - t0) * 1000.0, 2)
    seg_ms = round((t_seg - t_prep) * 1000.0, 2)
    feat_ms = round((t_feat - t_seg) * 1000.0, 2)
    clf_ms = round((t_infer - t_feat) * 1000.0, 2)
    total_ms = round((t_infer - t0) * 1000.0, 2)

    mask_status = (
        'Fallback Seluruh Citra (Segmentasi P1 Gagal)'
        if seg_failed
        else 'Optimal / Stabil (K-Means P1)'
    )

    response: dict[str, Any] = {
        'filename': file.filename,
        'pipeline': 'P1 + SVM',
        'prediction': CLASSES[pred_id],
        'label_id': pred_id,
        'status_id': 'TERINFEKSI' if pred_id == 1 else 'SEHAT',
        'decision_score': round(score, 4),
        'confidence_level': confidence_label(score),
        'confidence': confidence_percent(score),
        'is_production_model': True,
        'mask_status': mask_status,
        'n_features': len(FEATURE_COLS),
        'mask_qc': {
            'seg_failed': bool(seg_failed),
            'shape_area_ratio': round(feats['shape_area_ratio'], 4),
            'shape_circularity': round(feats['shape_circularity'], 4),
        },
        'features': build_feature_groups(feats),
        'xai_top_features': xai_top_features,
        'timing': {
            'preprocessing_ms': round(prep_ms + seg_ms, 2),
            'feature_extraction_ms': feat_ms,
            'inference_ms': clf_ms,
            'total_ms': total_ms,
        },
        'inference_ms': total_ms,
        'disclaimer': DISCLAIMER,
    }
    if include_visual:
        response['visuals'] = make_visual_overlays(img, mask)
    return response
