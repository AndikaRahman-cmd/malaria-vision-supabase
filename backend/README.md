# Backend API Klasifikasi Citra Sel Malaria (`P1 + SVM`)

Backend FastAPI ini menjalankan **1 model terbaik hasil penelitian Kelompok 4**:
- **Praproses**: Resize `128x128` + konversi CIE L\*a\*b\* + CLAHE pada kanal `L*`
- **Segmentasi P1**: K-Means (`k=3`) pada CIE L\*a\*b\* + pembersihan morfologi (Opening 3x3, Closing 5x5, Fill Holes, Largest CC)
- **Ekstraksi Fitur**: **46 fitur handcrafted** (6 bentuk, 18 warna RGB/Lab, 12 GLCM, 10 LBP)
- **Klasifier**: **SVM Linear (`C=10`)** dengan `StandardScaler` dari `malaria_p1_svm.joblib`

---

## 1. Cara Menjalankan Server API

### Opsi A — Menjalankan dari folder `backend/` proyek ini (disarankan, termasuk 46 fitur lengkap di UI)

```powershell
cd "d:\AndroidStudioProjects\malaria-vision-supabase\backend"
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app:app --host 0.0.0.0 --port 8000
```

Atau menggunakan `.venv` yang sudah terpasang di `D:\Tugas kuliah\malaria-api`:

```powershell
cd "d:\AndroidStudioProjects\malaria-vision-supabase\backend"
& "D:\Tugas kuliah\malaria-api\.venv\Scripts\uvicorn.exe" app:app --host 0.0.0.0 --port 8000
```

### Opsi B — Menjalankan langsung dari `D:\Tugas kuliah\malaria-api`

Aplikasi Flutter ini juga **langsung kompatibel** dengan `D:\Tugas kuliah\malaria-api\app.py` tanpa perlu mengubah kode di sana:

```powershell
cd "D:\Tugas kuliah\malaria-api"
.\.venv\Scripts\uvicorn.exe app:app --host 0.0.0.0 --port 8000
```

*(Gunakan `--host 0.0.0.0` agar server dapat diakses dari emulator Android maupun HP fisik dalam satu jaringan WiFi.)*

---

## 2. Endpoint Aktif

| Method & Path | Fungsi |
|---|---|
| `GET /` | Informasi singkat layanan & URL Swagger `/docs` |
| `GET /health` | Cek status model (`P1 + SVM`, `n_features: 46`, `best_params`) |
| `POST /predict?include_visual=true` | Upload `multipart/form-data` field `file` (PNG/JPG) untuk klasifikasi + visual base64 |

Dokumentasi interaktif tersedia di: `http://127.0.0.1:8000/docs`

---

## 3. Alamat Server di Aplikasi Flutter

- **Android Emulator**: `http://10.0.2.2:8000` (default otomatis di Android)
- **Chrome Web / Windows Desktop**: `http://localhost:8000` (default otomatis di Web/Desktop)
- **HP Android Fisik (satu WiFi)**:
  1. Cek IPv4 laptop lewat `ipconfig` (misalnya `192.168.1.15`).
  2. Buka ikon server di halaman **Deteksi** atau **Akun -> Server API Malaria (P1 + SVM)**.
  3. Isi `http://192.168.1.15:8000`, ketuk **Tes Koneksi**, lalu **Simpan**.
- **Override saat build/run**:
  ```bash
  flutter run --dart-define=API_BASE_URL=http://192.168.1.15:8000
  ```
