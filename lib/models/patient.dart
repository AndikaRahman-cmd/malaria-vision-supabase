/// Data pasien (entitas CRUD utama). Tabel Supabase: `patients`.
class Patient {
  final String id;
  final String userId;
  String medicalRecordNo; // Nomor rekam medis (unik per pengguna)
  String fullName;
  int age;
  String gender; // 'L' | 'P'
  String? complaint;
  final DateTime createdAt;

  Patient({
    required this.id,
    required this.userId,
    required this.medicalRecordNo,
    required this.fullName,
    required this.age,
    required this.gender,
    required this.createdAt,
    this.complaint,
  });

  bool get isMale => gender == 'L';
  String get genderLabel => isMale ? 'Laki-laki' : 'Perempuan';

  factory Patient.fromMap(Map<String, dynamic> m) => Patient(
    id: m['id'].toString(),
    userId: m['user_id'].toString(),
    medicalRecordNo: (m['medical_record_no'] ?? '').toString(),
    fullName: (m['full_name'] ?? '').toString(),
    age: (m['age'] as num?)?.toInt() ?? 0,
    gender: (m['gender'] ?? 'L').toString(),
    complaint: m['complaint'] as String?,
    createdAt:
        DateTime.tryParse((m['created_at'] ?? '').toString())?.toLocal() ??
        DateTime.now(),
  );
}
