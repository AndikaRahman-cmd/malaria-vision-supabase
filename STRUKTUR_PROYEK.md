# Struktur Proyek & Panduan Live Coding

Dokumen ini untuk menjelaskan kode saat presentasi. Aplikasi memakai pola sederhana tiga lapis:

```
Layar (screens/)  →  Service (services/)  →  Supabase (data) / Flask (analisis citra)
   tampilan UI         logika & data
```

Aturan yang bisa kamu sebut saat menjelaskan: **layar tidak pernah bicara langsung ke database**. Layar memanggil
service, dan service yang berbicara dengan Supabase. Karena itu mengubah cara penyimpanan data tidak perlu mengubah layar.

## 1. Pohon direktori

```
malaria-vision-supabase/
├── lib/                                  ← SEMUA kode aplikasi Flutter (Dart)
│   ├── main.dart                         ← titik masuk app + AuthGate (login → halaman utama)
│   ├── core/
│   │   └── app_config.dart               ← pengaturan: kredensial Supabase, peran
│   ├── models/                           ← bentuk data (class)
│   │   ├── patient.dart                  ← Patient (data pasien — entitas CRUD)
│   │   ├── scan_record.dart              ← ScanRecord (riwayat scan) + UserProfile
│   │   └── segmentation_result.dart      ← hasil analisis, data contoh, fromBackend()
│   ├── services/                         ← logika data (dipanggil layar; tidak ada UI)
│   │   ├── auth_service.dart             ← login, daftar, logout, profil, ganti password
│   │   ├── scan_service.dart             ← CRUD riwayat scan
│   │   ├── patient_service.dart          ← CRUD data pasien
│   │   ├── api_service.dart              ← kirim citra ke backend Flask (/api/analyze)
│   ├── screens/                          ← halaman (UI)
│   │   ├── splash_screen.dart            ← layar pembuka
│   │   ├── setup_required_screen.dart    ← peringatan bila Supabase belum diisi
│   │   ├── auth/
│   │   │   ├── auth_layout.dart          ← kerangka login/daftar + validator form
│   │   │   ├── login_screen.dart         ← halaman LOGIN
│   │   │   └── register_screen.dart      ← halaman REGISTRASI
│   │   ├── main/
│   │   │   ├── main_shell.dart           ← menu bawah 5 tab
│   │   │   └── home_screen.dart          ← tab BERANDA (statistik)
│   │   ├── lab_workspace_screen.dart     ← tab SCAN (ambil foto, hasil, simpan)
│   │   ├── history_screen.dart           ← tab RIWAYAT (daftar, cari, filter, hapus)
│   │   ├── scan_detail_screen.dart       ← DETAIL hasil scan (ubah catatan, hapus)
│   │   ├── patients_screen.dart          ← tab PASIEN (daftar CRUD)
│   │   ├── patient_form_screen.dart      ← form TAMBAH / UBAH pasien
│   │   ├── compare_screen.dart           ← BANDINGKAN metode B0/B1/B2/P1
│   │   └── profile_screen.dart           ← tab PROFIL
│   ├── theme/
│   │   └── app_theme.dart                ← warna & gaya teks
│   └── widgets/                          ← komponen UI yang dipakai ulang
│       ├── common_widgets.dart           ← kartu, tombol, input, chip, RecordImage, snack
│       ├── mask_split_inspector.dart     ← slider citra vs mask
│       └── feature_breakdown_card.dart   ← kartu fitur bentuk/warna/tekstur & latensi
├── backend/                              ← server Python (OLEH TEMAN)
│   ├── app.py                            ← endpoint /api/health dan /api/analyze
│   ├── pipeline.py                       ← segmentasi + ekstraksi fitur
│   ├── model_manager.py                  ← muat model SVM/KNN (.pkl)
│   └── models/                           ← tempat file .pkl
├── supabase/
│   └── schema.sql                        ← tabel profiles, scans, patients + keamanan (RLS)
├── android/  ios/  web/  linux/ ...      ← folder platform (dibuat Flutter, jarang disentuh)
├── test/widget_test.dart                 ← tes sederhana
├── pubspec.yaml                          ← daftar paket (supabase_flutter, image_picker, ...)
├── README.md                             ← ringkasan + cara menjalankan
├── SETUP_SUPABASE.md                     ← panduan Supabase
├── API_CONTRACT.md                       ← format API untuk backend
└── STRUKTUR_PROYEK.md                    ← file ini
```

## 2. Peta CRUD (jawaban: CRUD ada di mana saja)

**Tampilan CRUD yang paling jelas untuk didemokan: tab _Pasien_** (menu bawah ke-4). Semua operasi terlihat di satu tempat.

### a. Data Pasien (CRUD lengkap, tab Pasien)
| Operasi | Cara di aplikasi | File | Fungsi |
|---|---|---|---|
| **Create** | Tombol "Tambah Pasien" → isi form → Simpan | `patient_form_screen.dart` | `_save()` → `PatientService.create()` |
| **Read** | Daftar pasien + kolom cari | `patients_screen.dart` | `_load()` → `PatientService.fetchAll()` |
| **Update** | Ketuk satu pasien → ubah → Simpan Perubahan | `patient_form_screen.dart` | `_save()` → `PatientService.update()` |
| **Delete** | Geser kartu ke kiri, atau ikon sampah di form | `patients_screen.dart`, `patient_form_screen.dart` | `_confirmDelete()` / `_delete()` → `PatientService.delete()` |

### b. Riwayat Scan
| Operasi | Cara di aplikasi | File | Fungsi |
|---|---|---|---|
| **Create** | Tab Scan → ambil foto → "Simpan ke Riwayat" | `lab_workspace_screen.dart` | `_saveToHistory()` → `ScanService.save()` |
| **Read** | Tab Riwayat (cari + filter), halaman Detail, statistik Beranda | `history_screen.dart`, `scan_detail_screen.dart`, `home_screen.dart` | `ScanService.fetchHistory()`, `fetchStatsRows()` |
| **Update** | Detail → ikon catatan → ubah kode sampel / catatan | `scan_detail_screen.dart` | `_editNotes()` → `ScanService.updateNotes()` |
| **Delete** | Geser item riwayat ke kiri, atau ikon sampah di Detail | `history_screen.dart`, `scan_detail_screen.dart` | `ScanService.delete()` |

Hasil prediksi dan confidence sengaja tidak bisa diubah, karena itu keluaran model, bukan data isian.

### c. Akun & Profil
| Operasi | Cara di aplikasi | File | Fungsi |
|---|---|---|---|
| **Create** | Halaman Registrasi | `register_screen.dart` | `_submit()` → `AuthService.signUp()` |
| **Read** | Tab Profil | `profile_screen.dart` | `_load()` → `AuthService.fetchProfile()` |
| **Update** | Ikon pensil (nama) dan "Ganti password" | `profile_screen.dart` | `_editProfile()`, `_changePassword()` |
| **Delete** | Belum ada (hapus akun tidak diimplementasikan) | — | — |

Data masuk ke tabel `patients`, `scans`, `profiles`, `research_notes` (lihat `supabase/schema.sql`).

## 3. Peta fitur → file → yang dijelaskan saat live coding

### Login (`screens/auth/login_screen.dart`)
1. `Form` + `TextFormField` dengan `validator` (`validateEmail`, `validatePassword` di `auth_layout.dart`).
2. Tombol Masuk memanggil `_submit()`: validasi form → `AuthService.signIn()`.
3. `AuthService.signIn()` memanggil Supabase Auth (`signInWithPassword`).
4. `AuthGate` di `main.dart` mendengarkan `AuthService.authChanges` (`StreamBuilder`), lalu otomatis menampilkan `MainShell`.
   Inilah alasan Login tidak perlu `Navigator.push` ke halaman utama.

### Registrasi (`screens/auth/register_screen.dart`)
Form nama, email, peran (tetap **Tenaga Medis**), password + konfirmasi. `_submit()` → `AuthService.signUp()` →
`Navigator.popUntil(first)` kembali ke root, lalu `AuthGate` menampilkan halaman utama.

### Beranda (`screens/main/home_screen.dart`)
`_load()` memakai `Future.wait` untuk mengambil profil, statistik, dan 3 scan terakhir sekaligus. Layar mendengarkan
`ScanService.revision` (`ValueNotifier`) sehingga **otomatis memuat ulang** setiap ada scan yang disimpan atau dihapus.

### Scan (`screens/lab_workspace_screen.dart`)
Alur: `_pickImage()` → `_runInferenceWithBackendOrFallback()` → `ApiService.analyze()` (kirim multipart ke Flask) →
`SegmentationAnalysisResult.fromBackend()` (ubah JSON jadi objek). Bila backend tidak terjangkau, jatuh ke data contoh dan diberi label
"simulasi". `_saveToHistory()` memanggil `ScanService.save()`. Widget tampilan: `mask_split_inspector.dart` (slider citra/mask) dan
`feature_breakdown_card.dart` (fitur & latensi).

### Riwayat (`screens/history_screen.dart`)
`_visible` memfilter daftar berdasarkan teks pencarian dan chip Parasitized/Uninfected. `Dismissible` menangani geser-untuk-hapus,
`confirmDismiss` menampilkan dialog konfirmasi sebelum `ScanService.delete()`.

### Detail Hasil (`screens/scan_detail_screen.dart`)
Menampilkan gambar lewat `RecordImage` (`common_widgets.dart`: memori / URL Storage / ilustrasi), tabel fitur, dan dialog `_editNotes()`.

### Data Pasien (`screens/patients_screen.dart`, `patient_form_screen.dart`, `services/patient_service.dart`)
Satu form dipakai dua mode: `patient == null` untuk tambah, `patient != null` untuk ubah. Validasi: nomor RM wajib dan unik, umur 0–120.
Di `PatientService`, kode error `23505` (Supabase) menolak nomor RM ganda.

### Bandingkan Metode (`screens/compare_screen.dart`)
`ApiService.analyzeAllMethods()` menjalankan B0, B1, B2, dan P1 **paralel** (`Future.wait`). Hasilnya ditampilkan di `DataTable`.


### Profil (`screens/profile_screen.dart`)
Edit profil, ganti password, status server (`ApiService.isOnline()`), dialog URL server (`showServerUrlDialog` di `common_widgets.dart`), logout.

### Lapisan service (`services/*`, `core/app_config.dart`)
Setiap service memakai `Supabase.instance.client`. URL dan key dikirim lewat `--dart-define=SUPABASE_URL=...` dan `--dart-define=SUPABASE_ANON_KEY=...`.

## 4. Catatan jujur
- Prediksi di mode simulasi adalah data contoh, bukan hasil model riset. Model SVM/KNN sungguhan menunggu backend dari teman.
- Hasil analisis yang disimpan dari mode simulasi ikut berlabel heuristik di halaman Detail.
