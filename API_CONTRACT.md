# Kontrak API Backend — untuk temanmu yang membuat backend

Aplikasi mobile sudah siap memanggil API dengan format di bawah. Kalau backend mengikuti format ini,
**aplikasi tidak perlu diubah sama sekali**. Cukup isi URL server di aplikasi
(ikon server di halaman Scan, atau **Profil → URL server backend**).

Contoh referensi yang sudah jalan: `backend/app.py` (Flask).

## 1. Cek koneksi

`GET /api/health` → status HTTP **200** bila server hidup (isi JSON bebas).

## 2. Analisis citra

`POST /api/analyze` — `multipart/form-data`

| Field | Tipe | Nilai |
|---|---|---|
| `file` | file | citra sel (PNG/JPG) |
| `method` | teks | `b0` \| `b1` \| `b2` \| `p1` |
| `classifier` | teks | `svm` \| `knn` |

### Respons sukses (HTTP 200)

```json
{
  "status": "success",
  "prediction": "Parasitized",
  "confidence": 96.4,
  "mask_status": "Optimal / Stabil",
  "mask_base64": "iVBORw0KGgo...",
  "is_production_model": true,
  "features": {
    "shape":   { "area": 5120.0, "perimeter": 281.3, "circularity": 0.81, "area_ratio": 0.42 },
    "color":   { "mean_l": 61.2, "std_l": 14.8, "mean_a": 18.5, "mean_b_ch": -6.1 },
    "texture": { "glcm_contrast": 4.2, "glcm_homogeneity": 0.71, "glcm_energy": 0.09, "lbp_energy": 0.13 }
  },
  "timing": { "preprocessing_ms": 41, "inference_ms": 3, "total_ms": 44 }
}
```

Aturan yang dipakai aplikasi:

- `prediction` harus persis **`"Parasitized"`** atau **`"Uninfected"`**.
- `confidence` berupa angka **0–100** (persen), bukan 0–1.
- `mask_base64` = gambar mask **PNG** dalam base64, **tanpa** awalan `data:image/png;base64,`. Boleh `null`.
- `is_production_model`: `true` bila memakai model terlatih (`.pkl`), `false` bila heuristik.
- `features` dikelompokkan menjadi `shape`, `color`, `texture`. Karena riset memakai **46 fitur**, kunci di dalamnya
  boleh berbeda/lebih banyak: halaman detail akan menampilkan **semua kunci apa adanya**.
  Kunci yang dipakai khusus (ringkasan & tabel perbandingan): `shape.area`, `shape.circularity`,
  `shape.area_ratio`, `color.mean_l`, `color.std_l`, `texture.glcm_contrast`. Kalau tidak ada, tampil 0 atau “-”.
- `timing.total_ms` dipakai di tabel perbandingan.

### Respons gagal

HTTP 400/500 dengan `{"error": "pesan yang bisa dibaca manusia"}`. Pesan itu ditampilkan ke pengguna.

## 3. Hal praktis

- Server harus bisa diakses dari HP: jalankan dengan `host='0.0.0.0'`, laptop & HP satu WiFi.
- Android emulator: `http://10.0.2.2:5000`. HP fisik: `http://IP-laptop:5000`.
- Aplikasi mengirim gambar sudah diperkecil (maks 800 px), satu sel per gambar.
- Batas waktu aplikasi 30 detik per permintaan (Bandingkan memanggil 4 metode paralel).

## 4. Login & riwayat (bagian ini dipegang siapa?)

Saat ini aplikasi memakai **mode dummy** (akun & riwayat di memori HP). Untuk versi nyata ada dua pilihan:

1. **Supabase** (sudah disiapkan: `supabase/schema.sql`, panduan `SETUP_SUPABASE.md`). Backend temanmu cukup
   mengurus `/api/analyze`. Paling cepat.
2. **Backend sendiri** untuk login & riwayat. Perlu endpoint tambahan (register, login, daftar scan, simpan scan,
   hapus scan) dan lapisan `lib/services/*` di aplikasi diganti agar memanggil endpoint itu.

Putuskan bersama, lalu kabari supaya aplikasi disesuaikan.
