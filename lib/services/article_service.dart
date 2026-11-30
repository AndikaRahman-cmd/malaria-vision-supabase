import '../models/article.dart';

/// Penyedia konten artikel edukasi & berita seputar malaria (read-only sesuai DESIGN.md 10).
class ArticleService {
  ArticleService._();

  static final List<MalariaArticle> _articles = [
    MalariaArticle(
      id: 'art-1',
      title: 'Mengenal Malaria dan Cara Pemeriksaan Apusan Darah Mikroskopis',
      category: ArticleCategories.education,
      summary:
          'Pahami bagaimana parasit Plasmodium menginfeksi sel darah merah serta peran pemeriksaan mikroskopis sebagai standar emas skrining malaria.',
      paragraphs: [
        'Malaria adalah penyakit infeksi yang disebabkan oleh parasit protozoa dari genus Plasmodium. Parasit ini masuk ke dalam tubuh manusia melalui gigitan nyamuk Anopheles betina yang terinfeksi, kemudian berkembang biak di hati sebelum menginfeksi sel darah merah (eritrosit).',
        'Pemeriksaan apusan darah tipis dan tebal dengan pewarnaan Giemsa masih menjadi standar rujukan utama (gold standard) dalam mengidentifikasi keberadaan parasit malaria, menentukan spesies, serta menilai kepadatan parasit.',
        'Teknologi kecerdasan buatan (AI) seperti CytoMal membantu melakukan skrining awal citra mikroskopis secara cepat. Meski demikian, hasil AI tetap harus dikonfirmasi oleh tenaga kesehatan atau laboratorium klinis untuk penetapan diagnosis dan terapi.',
      ],
      keyPoints: [
        'Disebabkan oleh parasit Plasmodium (terutama P. falciparum dan P. vivax di Indonesia).',
        'Apusan darah tipis membantu mengenali morfologi cincin trofozoit di dalam eritrosit.',
        'Deteksi dini mempercepat penanganan medis dan menurunkan risiko komplikasi berat.',
      ],
      references: [
        'World Health Organization (WHO) — World Malaria Report & Microscopy Learner’s Guide.',
        'Kementerian Kesehatan RI — Buku Saku Penatalaksanaan Kasus Malaria.',
      ],
      publishedAt: DateTime(2026, 11, 20),
      readMinutes: 4,
      isFeatured: true,
      illustrationKey: 'microscope',
    ),
    MalariaArticle(
      id: 'art-2',
      title: 'Waspadai Gejala Awal Malaria: Demam Menggigil Hingga Anemia',
      category: ArticleCategories.symptoms,
      summary:
          'Kenali tanda klinis khas malaria sejak hari pertama agar tidak tertukar dengan demam biasa atau infeksi virus lainnya.',
      paragraphs: [
        'Gejala malaria umumnya muncul 10 hingga 15 hari setelah gigitan nyamuk yang membawa parasit. Pada fase awal, gejala sering menyerupai flu sehingga kerap diabaikan.',
        'Trias malaria klasik meliputi fase dingin (menggigil hebat), fase panas (demam tinggi hingga di atas 39°C disertai sakit kepala dan nyeri otot), serta fase berkeringat banyak saat suhu tubuh menurun.',
        'Segera kunjungi fasilitas kesehatan apabila Anda mengalami demam setelah bepergian dari wilayah endemis malaria, atau jika muncul tanda bahaya seperti lemas ekstrem, muntah berulang, sesak napas, atau penurunan kesadaran.',
      ],
      keyPoints: [
        'Demam siklik disertai menggigil, sakit kepala, mual, dan pegal-pegal.',
        'Tanda bahaya malaria berat memerlukan penanganan darurat di rumah sakit.',
        'Jangan mengonsumsi obat antimalaria tanpa resep dan konfirmasi tes darah.',
      ],
      references: [
        'Centers for Disease Control and Prevention (CDC) — Malaria Clinical Guidance.',
        'Kemenkes RI — Pedoman Nasional Pelayanan Kedokteran Tata Laksana Malaria.',
      ],
      publishedAt: DateTime(2026, 11, 16),
      readMinutes: 3,
      illustrationKey: 'thermometer',
    ),
    MalariaArticle(
      id: 'art-3',
      title: 'Siklus Penularan Nyamuk Anopheles dan Waktu Aktif Menggigit',
      category: ArticleCategories.transmission,
      summary:
          'Ketahui habitat berkembang biak nyamuk Anopheles dan bagaimana rantai penularan parasit terjadi antarmanusia.',
      paragraphs: [
        'Berbeda dengan nyamuk Aedes aegypti penyebab DBD yang aktif di siang hari, nyamuk Anopheles pembawa malaria umumnya aktif menggigit pada sore hari menjelang malam hingga dini hari.',
        'Nyamuk Anopheles betina membutuhkan darah untuk mematangkan telurnya. Ketika mengisap darah penderita malaria, gametosit parasit masuk ke tubuh nyamuk, berkembang menjadi sporozoit, lalu ditularkan ke orang lain pada gigitan berikutnya.',
        'Genangan air alami seperti rawa, laguna, persawahan, hingga parit berair tenang di sekitar pemukiman dapat menjadi tempat perkembangbiakan larva Anopheles.',
      ],
      keyPoints: [
        'Vektor utama adalah nyamuk Anopheles betina yang aktif saat senja hingga malam.',
        'Malaria tidak menular lewat kontak fisik biasa, udara, atau berbagi makanan.',
        'Mengendalikan tempat perindukan nyamuk membantu memutus rantai penularan.',
      ],
      references: [
        'WHO — Vector Control Guidelines for Malaria.',
      ],
      publishedAt: DateTime(2026, 11, 12),
      readMinutes: 3,
      illustrationKey: 'shield',
    ),
    MalariaArticle(
      id: 'art-4',
      title: 'Langkah Praktis Pencegahan Malaria di Rumah dan Saat Bepergian',
      category: ArticleCategories.prevention,
      summary:
          'Mulai dari kelambu berinsektisida, penggunaan losion antinyamuk, hingga konsultasi profilaksis sebelum perjalanan ke daerah endemis.',
      paragraphs: [
        'Pencegahan malaria bertumpu pada perlindungan diri dari gigitan nyamuk dan pengendalian lingkungan. Langkah paling efektif di rumah adalah tidur menggunakan kelambu berinsektisida tahan lama (LLIN) serta memasang kasa nyamuk pada ventilasi.',
        'Saat beraktivitas di luar ruangan pada malam hari di wilayah endemis, gunakan pakaian berlengan panjang, celana panjang berwarna terang, serta oleskan repelan yang mengandung DEET atau picaridin sesuai aturan pakai.',
        'Bagi pelancong yang akan menuju daerah dengan risiko penularan tinggi, konsultasikan dengan dokter setidaknya 2 minggu sebelum keberangkatan untuk evaluasi kebutuhan kemoprofilaksis.',
      ],
      keyPoints: [
        'Tidur dengan kelambu berinsektisida (LLIN) di area berisiko.',
        'Gunakan pakaian tertutup dan losion antinyamuk saat sore hingga malam.',
        'Jaga kebersihan lingkungan dan aliran air di sekitar tempat tinggal.',
      ],
      references: [
        'Kemenkes RI — Program Eliminasi Malaria Nasional.',
        'WHO — Malaria Prevention and Chemoprevention.',
      ],
      publishedAt: DateTime(2026, 11, 8),
      readMinutes: 4,
      illustrationKey: 'prevention',
    ),
    MalariaArticle(
      id: 'art-5',
      title: 'Segmentasi Warna CIE Lab & K-Means pada Citra Eritrosit Malaria',
      category: ArticleCategories.research,
      summary:
          'Ringkasan riset bagaimana partisi ruang warna CIE Lab meningkatkan pemisahan kromatin Giemsa dibandingkan thresholding global.',
      paragraphs: [
        'Variasi pencahayaan mikroskop dan ketebalan pewarnaan Giemsa sering membuat metode segmentasi konvensional seperti Otsu (B1) mengalami under-segmentation pada sitoplasma sel darah merah.',
        'Pendekatan klasterisasi K-Means pada ruang warna CIE L*a*b* (P1) memisahkan komponen luminansi (L*) dari kromatisitas (a* dan b*), sehingga bintik kromatin berwarna magenta-ungu pada fase ring dapat diisolasi secara lebih stabil.',
        'Kombinasi fitur bentuk (area, sirkularitas), statistik warna, serta tekstur GLCM dan LBP yang diekstrak dari mask P1 terbukti memberikan pemisahan kelas yang konsisten pada klasifier SVM maupun KNN.',
      ],
      keyPoints: [
        'Ruang warna CIE Lab memisahkan intensitas cahaya dari informasi warna pewarnaan.',
        'Fitur GLCM Contrast dan simpangan baku L* menjadi indikator kuat keberadaan parasit.',
        'Evaluasi komparatif B0, B1, B2, dan P1 membantu peneliti memvalidasi kualitas mask.',
      ],
      references: [
        'NIH National Library of Medicine — Malaria Cell Images Dataset (Rajaraman et al.).',
        'Dokumentasi Pipeline Pengolahan Citra Digital — CytoMal Research Group.',
      ],
      publishedAt: DateTime(2026, 11, 3),
      readMinutes: 5,
      illustrationKey: 'research',
    ),
    MalariaArticle(
      id: 'art-6',
      title: 'Target Eliminasi Malaria 2030: Peran Inovasi Skrining Digital',
      category: ArticleCategories.news,
      summary:
          'Kolaborasi fasilitas layanan primer dan alat bantu skrining berbasis AI memperluas akses deteksi cepat di wilayah kepulauan.',
      paragraphs: [
        'Upaya eliminasi malaria nasional terus menunjukkan kemajuan positif dengan semakin banyaknya kabupaten dan kota yang memperoleh sertifikat bebas malaria.',
        'Tantangan utama di lapangan mencakup distribusi tenaga mikroskopis terlatih serta beban pembacaan slide darah di wilayah terpencil. Alat bantu berbasis pengolahan citra dan AI berpotensi membantu prioritisasi pembacaan slide.',
        'Dengan integrasi pencatatan digital yang terstruktur serta edukasi masyarakat yang konsisten, skrining dini dan tindak lanjut medis diharapkan dapat berjalan lebih cepat dan akurat.',
      ],
      keyPoints: [
        'Transformasi digital memperkuat pelaporan dan dokumentasi hasil skrining.',
        'AI berperan sebagai pendamping (decision support), bukan pengganti tenaga mikroskopis.',
        'Edukasi publik tetap menjadi fondasi keberhasilan eliminasi malaria.',
      ],
      references: [
        'Kementerian Kesehatan RI — Situasi Terkini Perkembangan Malaria di Indonesia.',
      ],
      publishedAt: DateTime(2026, 10, 28),
      readMinutes: 3,
      illustrationKey: 'news',
    ),
  ];

  static List<MalariaArticle> fetchAll({String? category, String? query}) {
    final q = (query ?? '').trim().toLowerCase();
    return _articles.where((a) {
      final catOk =
          category == null ||
          category == ArticleCategories.all ||
          a.category == category;
      if (!catOk) return false;
      if (q.isEmpty) return true;
      return a.title.toLowerCase().contains(q) ||
          a.summary.toLowerCase().contains(q) ||
          a.category.toLowerCase().contains(q);
    }).toList();
  }

  static MalariaArticle get featured =>
      _articles.firstWhere((a) => a.isFeatured, orElse: () => _articles.first);

  static List<MalariaArticle> fetchHighlights({int count = 3}) =>
      _articles.take(count).toList();
}
