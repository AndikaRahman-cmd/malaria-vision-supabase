/// Model dokumentasi catatan penelitian khusus peran Peneliti (DESIGN.md 9.9).
class ResearchNote {
  final String id;
  final String userId;
  String title;
  String category;
  String summary;
  String methodology;
  String observation;
  String? linkedScanId;
  String? linkedSampleCode;
  final DateTime createdAt;
  DateTime updatedAt;

  ResearchNote({
    required this.id,
    required this.userId,
    required this.title,
    required this.category,
    required this.summary,
    required this.methodology,
    required this.observation,
    this.linkedScanId,
    this.linkedSampleCode,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ResearchNote.fromMap(Map<String, dynamic> m) {
    final created =
        DateTime.tryParse((m['created_at'] ?? '').toString())?.toLocal() ??
        DateTime.now();
    return ResearchNote(
      id: m['id'].toString(),
      userId: m['user_id'].toString(),
      title: (m['title'] ?? '').toString(),
      category: (m['category'] ?? 'Evaluasi Model').toString(),
      summary: (m['summary'] ?? '').toString(),
      methodology: (m['methodology'] ?? '').toString(),
      observation: (m['observation'] ?? '').toString(),
      linkedScanId: m['linked_scan_id'] as String?,
      linkedSampleCode: m['linked_sample_code'] as String?,
      createdAt: created,
      updatedAt:
          DateTime.tryParse((m['updated_at'] ?? '').toString())?.toLocal() ??
          created,
    );
  }

  Map<String, dynamic> toExportMap() => {
    'id': id,
    'title': title,
    'category': category,
    'summary': summary,
    'methodology': methodology,
    'observation': observation,
    'linked_scan_id': linkedScanId,
    'linked_sample_code': linkedSampleCode,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}
