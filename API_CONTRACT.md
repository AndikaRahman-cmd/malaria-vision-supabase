# Kontrak API Backend — Malaria `P1 + SVM` (FastAPI)

Aplikasi Flutter (`lib/services/api_service.dart`) terhubung ke API FastAPI pada port **8000** menggunakan model terbaik tunggal **P1 (K-Means CIE L\*a\*b\* + Morfologi) + SVM Linear (`C=10`)** dari `malaria_p1_svm.joblib`.

Aplikasi kompatibel langsung dengan:
- `backend/app.py` di proyek ini (mengembalikan prediksi, visual base64, plus 46 fitur & rincian timing), maupun
- `D:\Tugas kuliah\malaria-api\app.py` asli (mengembalikan prediksi, `decision_score`, `confidence_level`, `mask_qc`, `inference_ms`, dan `visuals`).

## 1. Cek Koneksi

`GET /health` -> HTTP **200**

```json
{
  "status": "ok",
  "pipeline": "P1 (K-Means CIE Lab + Morfologi) + SVM",
  "n_features": 46,
  "classes": ["Uninfected", "Parasitized"],
  "best_params": { "clf__C": 10, "clf__kernel": "linear" }
}
```

## 2. Prediksi Citra Sel Malaria

`POST /predict?include_visual=true` — `multipart/form-data`

| Field | Tipe | Keterangan |
|---|---|---|
| `file` | file | Citra sel darah mikroskopis (PNG/JPG) |

### Respons Sukses (HTTP 200)

```json
{
  "filename": "sample.png",
  "pipeline": "P1 + SVM",
  "prediction": "Parasitized",
  "label_id": 1,
  "status_id": "TERINFEKSI",
  "decision_score": 2.418,
  "confidence_level": "Tinggi",
  "confidence": 91.82,
  "is_production_model": true,
  "mask_status": "Optimal / Stabil (K-Means P1)",
  "mask_qc": {
    "seg_failed": false,
    "shape_area_ratio": 0.4215,
    "shape_circularity": 0.8123
  },
  "inference_ms": 44.2,
  "visuals": {
    "preprocessed_clahe_png": "data:image/png;base64,...",
    "mask_p1_png": "data:image/png;base64,...",
    "contour_overlay_png": "data:image/png;base64,..."
  },
  "features": {
    "shape": { "area": 5120.0, "perimeter": 281.3, "circularity": 0.8123, "area_ratio": 0.4215 },
    "color": { "mean_l": 61.2, "std_l": 14.8, "mean_a": 18.5, "mean_b_ch": -6.1 },
    "texture": { "glcm_contrast": 4.2, "glcm_homogeneity": 0.71, "glcm_energy": 0.09, "lbp_energy": 0.13 }
  },
  "timing": {
    "preprocessing_ms": 28.4,
    "feature_extraction_ms": 13.8,
    "inference_ms": 2.0,
    "total_ms": 44.2
  }
}
```

### Catatan Normalisasi di Flutter (`ApiService`)

- Jika `confidence` belum dikirim server (seperti di `malaria-api` asli), Flutter menghitungnya dari `decision_score` menggunakan sigmoid `1 / (1 + exp(-|score|)) * 100` (skala 50.0–99.9%) dan tetap menampilkan `decision_score` serta `confidence_level` asli.
- Prefix `data:image/png;base64,` pada `visuals.mask_p1_png` dan `visuals.contour_overlay_png` otomatis dibersihkan sebelum `base64Decode`.
- Jika `features` tidak dikirim server, halaman Peneliti hanya menampilkan metrik nyata dari `mask_qc` dan `decision_score` tanpa angka nol palsu.
- Respons error HTTP 400/500 dengan `{"detail": "..."}` ditampilkan langsung ke pengguna.
