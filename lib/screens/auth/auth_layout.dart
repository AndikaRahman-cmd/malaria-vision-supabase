/// Validator standar untuk form autentikasi CytoMal.
String? validateName(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Nama lengkap wajib diisi.';
  if (s.length < 3) return 'Nama minimal 3 karakter.';
  return null;
}

String? validateEmail(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Alamat email wajib diisi.';
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
  if (!ok) return 'Format alamat email tidak valid.';
  return null;
}

String? validatePassword(String? v) {
  final s = v ?? '';
  if (s.isEmpty) return 'Kata sandi wajib diisi.';
  if (s.length < 6) return 'Kata sandi minimal 6 karakter.';
  return null;
}

String cleanErrorMessage(Object e) =>
    e.toString().replaceFirst('Exception: ', '').trim();
