# DESIGN.md
# Malaria Detection App

> Dokumen ini merupakan pedoman utama desain UI/UX aplikasi deteksi malaria berbasis AI. Seluruh implementasi antarmuka harus mengikuti sistem desain yang ditetapkan di sini agar konsisten di seluruh halaman dan komponen aplikasi.

---

## 1. Product Overview

### 1.1 Product Description

Aplikasi mobile berbasis Flutter yang menggunakan Artificial Intelligence (AI) untuk membantu mendeteksi malaria melalui analisis gambar mikroskopis sampel darah.

Aplikasi dirancang untuk menyediakan pengalaman penggunaan yang mudah dipahami oleh masyarakat umum sekaligus memberikan informasi analisis yang lebih mendalam bagi peneliti.

### 1.2 User Roles

Aplikasi hanya memiliki dua jenis pengguna:

**1. Masyarakat Umum**
- Mengunggah gambar mikroskopis untuk dianalisis.
- Melihat hasil prediksi AI.
- Mengakses riwayat pemeriksaan.
- Membaca artikel dan informasi seputar malaria.
- Mengelola profil dan akun.

**2. Peneliti**
- Menggunakan fitur deteksi AI.
- Melihat hasil prediksi beserta informasi teknis.
- Mengakses riwayat analisis.
- Menambahkan dokumentasi atau catatan penelitian.
- Mengakses informasi model yang digunakan.
- Mengekspor data analisis sesuai hak akses.
- Mengakses riwayat pemeriksaan.
- Membaca artikel dan informasi seputar malaria.
- Mengelola profil dan akun.

Kedua role menggunakan satu aplikasi dan satu sistem desain. Perbedaan pengalaman diterapkan melalui konten, informasi, dan hak akses, bukan dengan membuat desain aplikasi yang terpisah.

Tidak terdapat role Admin di dalam aplikasi mobile ini.

---

## 2. Design Direction

### 2.1 Design Identity

**Modern Clinical & Approachable**

Karakter desain yang ingin dicapai:
- Clinical: mencerminkan aplikasi kesehatan yang profesional dan terpercaya.
- Modern: menggunakan pendekatan visual modern dan minimalis.
- Approachable: tetap ramah dan mudah digunakan oleh masyarakat umum.
- Structured: memiliki hierarki informasi dan tata letak yang terorganisasi.
- Balanced: menggabungkan kesan profesional dan kenyamanan visual.

### 2.2 Visual Principles

1. Prioritaskan keterbacaan dan kejelasan informasi.
2. Gunakan whitespace yang cukup.
3. Hindari dekorasi yang tidak memiliki fungsi.
4. Gunakan warna secara konsisten.
5. Terapkan komponen dengan bentuk sederhana dan proporsional.
6. Gunakan visualisasi data hanya ketika benar-benar membantu pengguna memahami informasi.
7. Hindari tampilan yang terlalu ramai atau terlihat seperti dashboard administratif.

### 2.3 General Layout

- Gunakan layout yang terstruktur.
- Terapkan horizontal page padding sebesar 20 px.
- Gunakan card untuk mengelompokkan informasi yang saling berkaitan.
- Hindari terlalu banyak card bertumpuk.
- Pertahankan konsistensi alignment dan spacing.
- Pastikan konten dapat menyesuaikan berbagai ukuran layar.

---

## 3. Color System

### 3.1 Primary Palette — Clinical Blue

| Token | Hex | Penggunaan |
|---|---|---|
| Primary Blue | `#356B9A` | Primary button, active navigation, CTA |
| Deep Navy | `#203D59` | Heading dan elemen penting |
| Secondary Blue | `#527FA5` | Secondary action |
| Soft Blue | `#91B8D6` | Decorative accent |
| Blue Tint | `#EAF2F8` | Background komponen informatif |

### 3.2 Neutral Palette

| Token | Hex | Penggunaan |
|---|---|---|
| Background | `#F5F7FA` | Background halaman |
| Surface | `#FFFFFF` | Card, modal, input |
| Text Primary | `#263747` | Teks utama |
| Text Secondary | `#718096` | Teks pendukung |
| Text Muted | `#9AA7B3` | Placeholder dan metadata |
| Border | `#E3E9EF` | Border dan divider |

### 3.3 Semantic Colors

| Token | Hex | Penggunaan |
|---|---|---|
| Success | `#27845B` | Status berhasil |
| Warning | `#D69A35` | Peringatan |
| Danger | `#C65B5B` | Error dan tindakan berisiko |
| Information | `#4389B9` | Informasi tambahan |

### 3.4 Color Usage

Distribusi warna yang disarankan:

- 55% White / Surface.
- 25% Neutral Background.
- 15% Primary Blue.
- 5% Accent dan Semantic Colors.

Distribusi ini merupakan pedoman visual, bukan aturan persentase yang kaku.

### 3.5 Color Rules

- Primary Blue menjadi warna utama identitas aplikasi.
- Deep Navy digunakan untuk heading, bukan menggantikan seluruh warna primary.
- Blue Tint digunakan sebagai latar pendukung.
- Semantic colors hanya digunakan untuk menyampaikan status atau kondisi.
- Jangan menggunakan warna merah atau hijau sebagai satu-satunya penanda hasil deteksi.
- Pastikan kontras teks dan background tetap terbaca.

---

## 4. Typography

### 4.1 Font Family

Gunakan **Manrope** sebagai satu-satunya font utama aplikasi.

Manrope dipilih karena memiliki karakter modern, bersih, profesional, dan tetap nyaman dibaca.

Jangan mengganti font dengan Inter atau font lain tanpa persetujuan.

### 4.2 Font Weights

| Weight | Value | Penggunaan |
|---|---:|---|
| Regular | 400 | Body text |
| Medium | 500 | Label dan navigation |
| SemiBold | 600 | Subheading |
| Bold | 700 | Heading |
| ExtraBold | 800 | Display tertentu |

### 4.3 Typography Scale

| Style | Size | Weight |
|---|---:|---:|
| Display | 32 px | 700 |
| H1 | 28 px | 700 |
| H2 | 24 px | 700 |
| H3 | 20 px | 600 |
| H4 | 18 px | 600 |
| Body Large | 16 px | 400 |
| Body | 14 px | 400 |
| Body Medium | 14 px | 500 |
| Label | 13 px | 500 |
| Caption | 12 px | 500 |
| Small | 11 px | 400 |

### 4.4 Typography Rules

- Gunakan Manrope secara konsisten.
- Heading harus memiliki hierarki yang jelas.
- Hindari terlalu banyak variasi ukuran font dalam satu halaman.
- Gunakan line height yang nyaman dibaca.
- Jangan menggunakan ExtraBold secara berlebihan.
- Sertakan file font Manrope di dalam assets proyek agar tidak bergantung pada unduhan font saat runtime.

---

## 5. Spacing System

Gunakan sistem spacing berbasis kelipatan 4 px.

| Token | Value |
|---|---:|
| XS | 4 px |
| SM | 8 px |
| MD | 12 px |
| LG | 16 px |
| XL | 20 px |
| 2XL | 24 px |
| 3XL | 32 px |
| 4XL | 40 px |
| 5XL | 48 px |

### Usage

- Horizontal page padding: 20 px.
- Card padding: 16–20 px.
- Section spacing: 24 px.
- Element spacing: 8–16 px.
- Form field spacing: 16 px.

Jangan menggunakan nilai spacing acak jika sudah tersedia token yang sesuai.

---

## 6. Shape, Radius & Elevation

### 6.1 Border Radius

| Component | Radius |
|---|---:|
| Badge | 6 px |
| Input | 10 px |
| Button | 12 px |
| Card | 16 px |
| Large Card | 20 px |
| Modal / Bottom Sheet | 20 px |
| Circular Button | 999 px |

### 6.2 Elevation

- Prioritaskan border halus dibandingkan shadow tebal.
- Card menggunakan border `#E3E9EF`.
- Shadow hanya digunakan untuk elemen yang membutuhkan pemisahan visual.
- Hindari efek glassmorphism, glow, dan gradient berlebihan.

---

## 7. Component Design System

### 7.1 Buttons

**Primary Button**
- Background: `#356B9A`.
- Text: `#FFFFFF`.
- Height: 48–52 px.
- Radius: 12 px.
- Font: Manrope SemiBold.
- Digunakan untuk tindakan utama.

**Secondary Button**
- Background: `#EAF2F8`.
- Text: `#356B9A`.
- Digunakan untuk tindakan pendukung.

**Outlined Button**
- Background: transparent.
- Border: `#E3E9EF`.
- Text: `#263747`.

**Destructive Button**
- Gunakan semantic Danger.
- Khusus tindakan seperti menghapus data.

### 7.2 Cards

- Background: White.
- Border: `#E3E9EF`.
- Radius: 16 px.
- Padding: 16–20 px.
- Shadow: none atau sangat halus.

Card harus memiliki tujuan yang jelas. Jangan membungkus setiap elemen kecil menggunakan card.

### 7.3 Input Fields

- Background: White.
- Border: `#E3E9EF`.
- Focus border: `#356B9A`.
- Radius: 10 px.
- Minimum height: 48 px.
- Label ditempatkan secara konsisten.
- Placeholder menggunakan Text Muted.

### 7.4 Badges

Gunakan badge untuk:
- Status analisis.
- Kategori artikel.
- Informasi model.
- Status dokumentasi.

Badge tidak boleh menggantikan penjelasan teks yang penting.

### 7.5 Icons

Gunakan ikon bergaya outlined dengan pendekatan visual yang konsisten.

Direkomendasikan:
- Lucide Icons.
- Gunakan ukuran 20–24 px untuk ikon standar.
- Gunakan ikon yang mudah dikenali.
- Hindari mencampurkan ikon filled dan outlined secara sembarangan.

---

## 8. Navigation System

### 8.1 Bottom Navigation Bar

Aplikasi menggunakan **Bottom Navigation Bar dengan lima item**.

Urutan navigasi dari kiri ke kanan wajib mengikuti susunan berikut:

| Posisi | Menu | Icon | Fungsi |
|---|---|---|---|
| 1 | Home | `house` | Halaman utama |
| 2 | Artikel | `newspaper` | Artikel dan berita malaria |
| 3 | Deteksi | `plus` | Mengunggah gambar untuk analisis AI |
| 4 | History | `history` | Riwayat hasil deteksi |
| 5 | Akun | `user-round` | Profil dan pengaturan akun |

### 8.2 Navigation Layout

- Navbar berada di bagian bawah layar.
- Navbar memiliki lima posisi dengan distribusi horizontal yang seimbang.
- Menu Home, Artikel, History, dan Akun menggunakan ikon dan label standar.
- Tombol Deteksi berada tepat di tengah.
- Tombol Deteksi dibuat lebih menonjol dibandingkan item navigasi lainnya.
- Gunakan lingkaran Primary Blue `#356B9A` dengan ikon plus berwarna putih.
- Ukuran tombol Deteksi lebih besar daripada ikon navigasi biasa.
- Tombol dapat sedikit menonjol ke atas dari area navbar.
- Label tombol tengah menggunakan teks "Deteksi".
- Gunakan background Surface dengan border atas yang halus.
- Perhatikan safe area bagian bawah perangkat.

### 8.3 Navigation Interaction

**Home**
- Membuka dashboard utama.

**Artikel**
- Membuka halaman kumpulan artikel, edukasi, dan berita malaria.

**Deteksi (+)**
- Menjadi primary action aplikasi.
- Ketika ditekan, membuka alur unggah gambar.
- Pengguna dapat memilih gambar dari galeri atau mengambil gambar melalui kamera.
- Jangan langsung menjalankan prediksi sebelum gambar dikonfirmasi pengguna.

**History**
- Membuka riwayat analisis milik pengguna yang sedang login.

**Akun**
- Membuka halaman profil dan pengaturan akun.

### 8.4 Navigation State

- Active navigation menggunakan Primary Blue.
- Inactive navigation menggunakan Text Secondary.
- Gunakan indikator aktif yang sederhana.
- Tombol Deteksi tetap terlihat paling menonjol, baik saat aktif maupun tidak aktif.
- Hindari animasi navigasi yang berlebihan.

### 8.5 Navigation Consistency

Susunan navbar harus sama untuk kedua role:

Home → Artikel → Deteksi (+) → History → Akun

Jangan mengubah urutan menu berdasarkan role.

Perbedaan hak akses dan konten diterapkan di dalam halaman masing-masing.

---

## 9. Page Design Guidelines

### 9.1 Splash Screen

Tujuan:
- Memperkenalkan identitas aplikasi.
- Menampilkan logo aplikasi.
- Menampilkan nama aplikasi.

Desain:
- Background menggunakan Surface atau Background.
- Logo menggunakan Primary Blue.
- Typography Manrope.
- Hindari animasi yang berlebihan.

### 9.2 Onboarding

Tujuan:
- Menjelaskan fungsi aplikasi.
- Memperkenalkan fitur deteksi.
- Menjelaskan keterbatasan hasil prediksi AI.

Desain:
- Ilustrasi medis yang sederhana.
- Heading singkat.
- Deskripsi ringkas.
- Indikator halaman onboarding.
- CTA yang jelas.

### 9.3 Authentication

Halaman:
- Login.
- Register.
- Forgot Password.
- Role Selection apabila diperlukan.

Desain:
- Form sederhana.
- Input yang mudah digunakan.
- Validasi yang jelas.
- Pesan error yang informatif.
- Jangan membuat halaman autentikasi terlalu padat.

### 9.4 Home

Home berfungsi sebagai dashboard utama.

Komponen yang dapat ditampilkan:
- Greeting pengguna.
- Informasi singkat mengenai aplikasi.
- CTA untuk melakukan deteksi.
- Ringkasan deteksi terakhir.
- Informasi edukasi malaria.
- Artikel pilihan.
- Informasi atau pengingat yang relevan.

Prioritaskan tombol Deteksi sebagai tindakan utama di halaman ini.

Jangan membuat dashboard terlalu ramai dengan statistik yang tidak diperlukan.

### 9.5 Artikel / Berita

Halaman ini berisi informasi seputar malaria.

Kategori konten:
- Edukasi malaria.
- Gejala malaria.
- Penularan malaria.
- Pencegahan malaria.
- Perkembangan penelitian.
- Berita dan informasi kesehatan.

Komponen:
- Search bar.
- Kategori artikel.
- Featured article.
- Daftar artikel.
- Thumbnail.
- Judul dan ringkasan.
- Tanggal publikasi.

Halaman detail artikel:
- Cover image.
- Judul.
- Kategori.
- Tanggal publikasi.
- Isi artikel.
- Referensi atau sumber informasi jika tersedia.

Gunakan layout editorial yang bersih dan nyaman dibaca.

### 9.6 Detection / Upload

Halaman ini merupakan salah satu fitur utama aplikasi.

Alur:
1. Pengguna menekan tombol Deteksi (+).
2. Pengguna memilih sumber gambar.
3. Pengguna mengunggah gambar dari galeri atau kamera.
4. Aplikasi menampilkan preview gambar.
5. Aplikasi melakukan pemeriksaan kualitas gambar.
6. Pengguna mengonfirmasi gambar.
7. Sistem menjalankan analisis AI.
8. Aplikasi menampilkan hasil analisis.

Komponen:
- Upload area.
- Camera action.
- Gallery action.
- Image preview.
- Image quality information.
- Confirm button.
- Loading state.

Desain:
- Upload area menggunakan Blue Tint.
- Ikon upload atau microscope.
- Instruksi singkat dan mudah dipahami.
- Preview gambar harus memiliki ukuran yang cukup.
- Tampilkan informasi jika gambar tidak memenuhi persyaratan analisis.

Jangan membuat loading progress palsu apabila sistem tidak menyediakan informasi progres aktual.

### 9.7 Detection Result

Halaman hasil menampilkan hasil prediksi AI.

Informasi dasar:
- Gambar yang dianalisis.
- Hasil prediksi.
- Confidence score.
- Waktu analisis.
- Informasi model yang digunakan.
- Penjelasan hasil.
- Rekomendasi tindak lanjut.

**Untuk Masyarakat Umum:**
- Gunakan bahasa sederhana.
- Prioritaskan penjelasan hasil.
- Tampilkan informasi tindak lanjut.
- Hindari istilah teknis yang tidak diperlukan.

**Untuk Peneliti:**
- Tampilkan informasi teknis tambahan.
- Confidence score.
- Model version.
- Detail prediksi.
- Catatan penelitian.
- Visualisasi tambahan apabila tersedia.
- Opsi ekspor sesuai hak akses.

Penting:
- Hasil AI bukan diagnosis medis.
- Confidence score merupakan tingkat keyakinan model terhadap prediksinya, bukan probabilitas seseorang terinfeksi malaria.
- Jangan menyatakan seseorang bebas malaria hanya berdasarkan hasil AI.
- Sertakan anjuran pemeriksaan oleh tenaga kesehatan untuk konfirmasi.

### 9.8 History

Menampilkan riwayat deteksi milik pengguna.

Komponen:
- Thumbnail gambar.
- Hasil prediksi.
- Tanggal analisis.
- Status.
- Tombol melihat detail.

Fitur:
- Melihat riwayat.
- Membuka detail hasil.
- Menghapus riwayat milik sendiri.
- Filter atau pencarian apabila diperlukan.

Gunakan layout list yang rapi dan mudah dipindai.

### 9.9 Research Documentation

Khusus untuk Peneliti.

Fitur:
- Membuat dokumentasi penelitian.
- Melihat dokumentasi.
- Mengedit dokumentasi milik sendiri.
- Menghapus dokumentasi milik sendiri.
- Menghubungkan catatan dengan hasil analisis.
- Mengekspor data sesuai izin.

Desain:
- Form dokumentasi sederhana.
- Metadata yang terstruktur.
- Daftar dokumentasi.
- Detail dokumentasi.
- Aksi edit dan hapus yang jelas.

Fitur ini tidak perlu ditampilkan sebagai item tambahan di navbar utama. Akses dapat diberikan melalui halaman Akun atau bagian khusus pada dashboard Peneliti.

### 9.10 Profile / Account

Komponen:
- Foto profil atau avatar.
- Nama pengguna.
- Email.
- Role.
- Edit profil.
- Pengaturan akun.
- Pengaturan privasi.
- Tentang aplikasi.
- Logout.

Kedua role menggunakan desain halaman akun yang sama.

Tampilkan fitur khusus Peneliti hanya ketika role pengguna adalah Peneliti.

---

## 10. CRUD & Data Interaction

Implementasi CRUD harus mengikuti kepemilikan data dan role pengguna.

| Data | Create | Read | Update | Delete |
|---|---|---|---|---|
| Akun sendiri | Register | Ya | Ya | Sesuai kebijakan akun |
| Gambar analisis | Upload | Ya | Tidak mengubah gambar asli | Ya |
| Hasil prediksi | Otomatis | Ya | Tidak | Sesuai kebijakan riwayat |
| History | Otomatis | Ya | Tidak | Ya |
| Dokumentasi penelitian | Ya | Ya | Ya | Ya |
| Feedback | Ya | Ya | Sesuai kebutuhan | Ya |
| Artikel | Tidak melalui aplikasi pengguna | Ya | Tidak | Tidak |

Ketentuan:
- Pengguna hanya boleh mengakses data miliknya sendiri.
- Peneliti mendapatkan fitur tambahan berdasarkan role.
- Hasil prediksi AI tidak boleh diedit secara manual seolah-olah merupakan hasil model.
- Perubahan atau penghapusan data harus memiliki konfirmasi yang sesuai.
- Jangan memberikan akses pengelolaan seluruh pengguna kepada salah satu role.

---

## 11. Interaction & Feedback

### Loading State
- Gunakan indikator loading yang sederhana.
- Berikan informasi mengenai proses yang sedang berjalan.
- Hindari animasi berlebihan.

### Empty State
- Gunakan ilustrasi atau ikon sederhana.
- Berikan penjelasan singkat.
- Sertakan CTA jika diperlukan.

### Error State
- Jelaskan penyebab error apabila diketahui.
- Berikan langkah yang dapat dilakukan pengguna.
- Hindari pesan error teknis yang tidak relevan.

### Success State
- Gunakan semantic Success.
- Berikan konfirmasi yang jelas.
- Jangan menggunakan notifikasi berlebihan.

### Confirmation
Gunakan dialog konfirmasi untuk:
- Menghapus riwayat.
- Menghapus dokumentasi.
- Logout.
- Tindakan penting lainnya.

---

## 12. Responsive Design

- Gunakan layout yang fleksibel.
- Pastikan tampilan bekerja pada berbagai ukuran perangkat.
- Gunakan scroll ketika konten melebihi tinggi layar.
- Hindari ukuran komponen yang bergantung pada satu resolusi.
- Pastikan bottom navigation tidak menutupi konten.
- Gunakan safe area untuk perangkat dengan notch dan navigation gesture.

---

## 13. Accessibility

- Pastikan kontras warna mencukupi.
- Gunakan ukuran teks yang mudah dibaca.
- Jangan mengandalkan warna sebagai satu-satunya penanda informasi.
- Tambahkan label aksesibilitas untuk ikon tanpa teks.
- Pastikan tombol memiliki area sentuh yang memadai.
- Gunakan bahasa yang mudah dipahami masyarakat umum.

---

## 14. Medical Image & Data Visualization

Karena aplikasi berhubungan dengan citra mikroskopis, visualisasi harus dibuat secara hati-hati.

Ketentuan:
- Gambar asli tidak boleh dimodifikasi tanpa keterangan.
- Bedakan gambar asli dan hasil visualisasi AI.
- Berikan label pada visualisasi tambahan.
- Jangan menambahkan visualisasi yang tidak dihasilkan oleh model atau sistem.
- Jangan mengarang nilai confidence score.
- Tampilkan informasi model dan waktu analisis apabila tersedia.
- Lindungi gambar dan data pengguna.
- Sediakan informasi kebijakan penyimpanan serta penghapusan data.

---

## 15. Flutter Implementation Guidelines

### 15.1 Design Tokens

Semua warna, typography, spacing, radius, dan ukuran komponen harus dikelola secara terpusat.

Contoh struktur:

```text
lib/
├── core/
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_text_styles.dart
│   │   ├── app_spacing.dart
│   │   ├── app_radius.dart
│   │   └── app_theme.dart
│   └── constants/
│
├── shared/
│   ├── widgets/
│   └── components/
│
├── features/
│   ├── home/
│   ├── articles/
│   ├── detection/
│   ├── history/
│   ├── account/
│   ├── profile/
│   └── research/
│
└── main.dart
```

Struktur tersebut merupakan rekomendasi pengorganisasian UI, bukan kewajiban untuk mengubah arsitektur proyek yang sudah berjalan.

### 15.2 Theme Configuration

Gunakan ThemeData untuk mengatur tema aplikasi secara global.

Hindari:
- Hardcoded color di setiap halaman.
- Typography yang dibuat berulang.
- Radius berbeda tanpa alasan.
- Komponen duplikat.
- Style yang tidak konsisten.

### 15.3 Reusable Components

Buat komponen reusable untuk:
- Primary Button.
- Secondary Button.
- Custom Input.
- Standard Card.
- Section Header.
- Status Badge.
- Empty State.
- Loading State.
- Bottom Navigation Bar.
- Confirmation Dialog.

### 15.4 Bottom Navigation Implementation

Gunakan satu komponen navigasi utama yang dipakai oleh kedua role.

Ketentuan:
- Lima item navigasi.
- Urutan tidak boleh berubah.
- Tombol Deteksi berada di tengah.
- Tombol Deteksi memiliki visual lebih menonjol.
- Setiap item memiliki label.
- Navigasi harus mendukung perpindahan halaman dengan state yang benar.
- Jangan menduplikasi navbar di setiap halaman.
- Pertimbangkan implementasi custom bottom navigation jika komponen standar tidak dapat memenuhi desain tombol tengah yang menonjol.

---

## 16. Design Constraints

Hal-hal yang tidak boleh dilakukan tanpa persetujuan:

1. Mengganti font Manrope.
2. Mengubah Clinical Blue menjadi palet warna lain.
3. Mengubah urutan lima item navbar.
4. Memindahkan tombol Deteksi dari posisi tengah.
5. Menghilangkan penekanan visual pada tombol Deteksi.
6. Membuat navbar terpisah untuk setiap role.
7. Menambahkan role Admin.
8. Mengubah alur bisnis hanya demi menyesuaikan desain.
9. Menghapus fitur yang sudah berjalan.
10. Mengubah API, database, atau model AI ketika tugas hanya berkaitan dengan UI.
11. Membuat data hasil analisis palsu untuk ditampilkan sebagai data nyata.
12. Mengubah arsitektur proyek tanpa alasan teknis dan persetujuan.

---

## 17. Instructions for AI Coding Agents

Dokumen ini merupakan sumber acuan utama untuk seluruh pekerjaan UI/UX aplikasi.

Ketika melakukan implementasi:

1. Baca dokumen ini sebelum mengubah tampilan.
2. Periksa struktur proyek dan komponen yang sudah tersedia.
3. Pertahankan teknologi dan arsitektur yang sedang digunakan.
4. Gunakan design tokens yang telah ditetapkan.
5. Gunakan Manrope secara konsisten.
6. Terapkan Clinical Blue pada seluruh halaman.
7. Pertahankan konsistensi komponen.
8. Terapkan Bottom Navigation Bar lima item sesuai urutan yang telah ditentukan.
9. Jadikan tombol Deteksi sebagai primary action di tengah navbar.
10. Pastikan tampilan kedua role tetap konsisten.
11. Jangan mengubah business logic, API, database, autentikasi, atau model AI apabila instruksi hanya meminta perubahan UI.
12. Jangan menghapus fungsionalitas yang sudah ada.
13. Pastikan seluruh halaman responsif.
14. Pastikan setiap tombol dan interaksi benar-benar berfungsi.
15. Jangan membuat elemen visual yang tidak memiliki fungsi atau tujuan jelas.

Jika terdapat konflik antara preferensi visual baru dan dokumen ini, prioritaskan instruksi terbaru dari pemilik proyek. Jangan membuat perubahan arsitektur atau fungsionalitas tanpa kebutuhan yang jelas.

---

## 18. Final Design Identity

| Aspect | Final Decision |
|---|---|
| Product | AI Malaria Detection App |
| Platform | Flutter Mobile |
| Design Direction | Modern Clinical & Approachable |
| Visual Character | Balanced |
| Primary Palette | Clinical Blue |
| Primary Color | `#356B9A` |
| Background | `#F5F7FA` |
| Surface | `#FFFFFF` |
| Typography | Manrope |
| Icon Style | Outlined / Lucide |
| Layout | Structured & Spacious |
| Component Style | Soft Rounded, Subtle Border |
| Navigation | Bottom Navigation Bar |
| Navigation Items | Home, Artikel, Deteksi (+), History, Akun |
| Primary Action | Upload Image / AI Detection |
| User Roles | Masyarakat Umum & Peneliti |
| Framework | Flutter |

**Final Design Principle:**

Build a modern, professional, and approachable clinical application. Keep the interface clean, structured, accessible, and consistent. Make AI-powered malaria detection the central experience, with the upload action prominently positioned at the center of the bottom navigation bar.