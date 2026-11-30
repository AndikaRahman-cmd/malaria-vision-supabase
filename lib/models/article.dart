/// Model artikel edukasi dan berita seputar malaria (DESIGN.md 9.5).
class MalariaArticle {
  final String id;
  final String title;
  final String category;
  final String summary;
  final List<String> paragraphs;
  final List<String> keyPoints;
  final List<String> references;
  final DateTime publishedAt;
  final int readMinutes;
  final bool isFeatured;
  final String illustrationKey;

  const MalariaArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    required this.paragraphs,
    required this.keyPoints,
    required this.references,
    required this.publishedAt,
    required this.readMinutes,
    this.isFeatured = false,
    this.illustrationKey = 'microscope',
  });
}

class ArticleCategories {
  ArticleCategories._();

  static const String all = 'Semua';
  static const String education = 'Edukasi';
  static const String symptoms = 'Gejala';
  static const String transmission = 'Penularan';
  static const String prevention = 'Pencegahan';
  static const String research = 'Penelitian';
  static const String news = 'Berita';

  static const List<String> values = [
    all,
    education,
    symptoms,
    transmission,
    prevention,
    research,
    news,
  ];
}
