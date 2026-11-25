# Urutan Pengerjaan & Setup Supabase — MalariaVision Lab

Ikuti berurutan. Estimasi total: 30–45 menit.

> **Catatan:** panduan ini hanya diperlukan bila kelompokmu memilih Supabase untuk login & riwayat.
> Untuk sekarang aplikasi berjalan dengan **mode dummy** (lihat README). Saat mengikuti panduan ini,
> jalankan aplikasi dengan `--dart-define=USE_DUMMY=false` (lihat Tahap 4 dan 6).

## Gambaran arsitektur

```
Flutter (HP)  ──login/data/foto──►  Supabase (Auth + Postgres + Storage)
      │
      └──────── foto untuk dianalisis ──────►  Flask backend (OpenCV + SVM/KNN)
```

- **Supabase**: akun, riwayat scan, penyimpanan foto.
- **Flask**: proses citra & klasifikasi (tidak bisa dilakukan Supabase).

---

## TAHAP 1 — Buat project Supabase

1. Buka https://supabase.com → **Sign in** → **New project**.
2. Isi nama (mis. `malaria-vision`), buat **database password** (simpan), pilih region terdekat (**Singapore**).
3. Tunggu project selesai dibuat (±2 menit).

## TAHAP 2 — Jalankan skema database

1. Menu kiri → **SQL Editor** → **New query**.
2. Salin seluruh isi file `supabase/schema.sql` → **Run**.
3. Pastikan sukses (“Success. No rows returned”). Ini membuat:
   - tabel `profiles` dan `scans`
   - trigger yang otomatis membuat profil saat user mendaftar
   - **Row Level Security** (user hanya bisa melihat data miliknya sendiri)
   - bucket Storage privat `scan-images` beserta policy-nya
4. Cek di **Table Editor** (ada `profiles`, `scans`) dan **Storage** (ada `scan-images`).

## TAHAP 3 — Atur Authentication

1. **Authentication → Providers → Email**: pastikan *Enabled*.
2. **Saat development**, matikan **Confirm email** supaya registrasi langsung bisa login
   (Authentication → Sign In / Providers → Email → *Confirm email* = off).
   Untuk produksi, nyalakan lagi.
3. (Opsional) **Authentication → URL Configuration**: isi *Site URL* bila memakai tautan reset password.

## TAHAP 4 — Ambil kredensial & isi ke aplikasi

1. **Project Settings → API**. Salin:
   - **Project URL** (`https://xxxx.supabase.co`)
   - **anon / public key**
2. Buka `lib/core/app_config.dart`, ganti `YOUR-PROJECT-REF` dan `YOUR-ANON-PUBLIC-KEY`.
   - atau jalankan dengan `--dart-define` (lebih aman, tidak ikut ter-commit):
     ```bash
     flutter run --dart-define=USE_DUMMY=false \
       --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=eyJ...
     ```
3. ⚠️ **Jangan pernah** memakai `service_role` key di aplikasi mobile. Hanya `anon` key.

## TAHAP 5 — Jalankan backend Flask

```bash
pip install flask opencv-python scikit-image scikit-learn numpy pillow joblib
python backend/app.py
```
- Emulator Android → URL default `http://10.0.2.2:5000` sudah benar.
- **HP fisik** → laptop & HP satu WiFi, cek IP laptop (`ipconfig` / `ifconfig`),
  lalu di aplikasi: ikon server (⛁) di halaman Scan atau **Profil → URL server backend**
  → isi `http://192.168.x.x:5000`.
- Taruh `scaler.pkl`, `svm_model.pkl`, `knn_model.pkl` di `backend/models/` bila sudah ada.
  Tanpa file itu, backend memakai mode **heuristik** (aplikasi akan memberi label peringatan).

## TAHAP 6 — Jalankan aplikasi Flutter

```bash
flutter pub get
flutter run --dart-define=USE_DUMMY=false
```
(Tanpa `--dart-define` aplikasi berjalan di mode dummy.)

Alur uji:
1. Splash → halaman **Login** → **Daftar** → buat akun.
2. Tab **Scan** → ambil foto/galeri → hasil muncul dari backend.
3. **Simpan ke Riwayat** → cek tab **Riwayat** dan **Beranda** (statistik berubah).
4. Buka detail → edit catatan → coba hapus.
5. **Beranda → Bandingkan** → satu citra dijalankan pada B0/B1/B2/P1.
6. **Profil** → edit nama, ganti password, logout, login lagi.

Cek di Supabase: **Table Editor → scans** (baris baru) dan **Storage → scan-images** (file foto).

---

## Pemecahan masalah

| Gejala | Penyebab / solusi |
|---|---|
| Layar “Supabase belum dikonfigurasi” | URL / anon key belum diisi (Tahap 4) |
| “Email atau password salah” padahal benar | Confirm email masih aktif & email belum dikonfirmasi |
| “Gagal memuat riwayat” / error `relation ... does not exist` | `schema.sql` belum dijalankan (Tahap 2) |
| Error `new row violates row-level security policy` saat simpan | Policy belum terbuat / user belum login — jalankan ulang `schema.sql` |
| Foto riwayat tidak tampil | Bucket `scan-images` belum dibuat atau policy storage belum ada |
| Badge “simulasi” / “backend tidak terjangkau” | Flask belum jalan, URL salah, atau HP & laptop beda WiFi |
| Kamera tidak terbuka di iOS | Pastikan izin kamera diizinkan (sudah ditambahkan di Info.plist) |

## Peta file (yang baru/diubah)

```
lib/core/app_config.dart              kredensial Supabase
lib/services/{auth,scan,api}_service  Supabase Auth, riwayat+Storage, REST Flask
lib/models/scan_record.dart           model riwayat & profil
lib/screens/auth/                     login, registrasi
lib/screens/main/                     bottom navigation, beranda
lib/screens/lab_workspace_screen.dart halaman Scan (kini memakai hasil backend asli)
lib/screens/history_screen.dart       riwayat (cari, filter, hapus)
lib/screens/scan_detail_screen.dart   detail hasil
lib/screens/compare_screen.dart       perbandingan 4 metode
lib/screens/profile_screen.dart       profil & pengaturan
supabase/schema.sql                   tabel, trigger, RLS, storage
```

## Catatan: model riset vs backend saat ini

- Notebook riset memakai **46 fitur** (KNN & SVM, 5-fold CV). Backend di folder `backend/` masih memakai
  **15 fitur** dan mode heuristik bila file `.pkl` belum ada, sehingga aplikasi sudah berjalan penuh untuk demo.
- Agar prediksi aplikasi sama dengan hasil di naskah, backend perlu memakai ekstraksi 46 fitur yang sama
  persis dengan skrip riset + model `.pkl` hasil training. Aplikasi Flutter tidak perlu diubah saat itu terjadi
  (kontrak API `/api/analyze` tetap sama).
- Dataset riset berisi citra **satu sel**. Gunakan citra sel yang sudah di-crop saat demo.
