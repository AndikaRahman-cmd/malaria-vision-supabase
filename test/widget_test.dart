import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malaria_vision_lab/core/theme/app_theme.dart';
import 'package:malaria_vision_lab/screens/auth/login_screen.dart';
import 'package:malaria_vision_lab/screens/auth/register_screen.dart';
import 'package:malaria_vision_lab/screens/setup_required_screen.dart';

void main() {
  testWidgets('Layar setup tampil bila Supabase belum dikonfigurasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SetupRequiredScreen()),
    );
    expect(find.text('Supabase belum dikonfigurasi'), findsOneWidget);
  });

  testWidgets('LoginScreen khusus peneliti tanpa peran Masyarakat Umum', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
    );
    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Alamat Email'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Masyarakat'), findsNothing);
  });

  testWidgets('RegisterScreen khusus peneliti (tanpa Masyarakat Umum & Admin)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const RegisterScreen()),
    );
    expect(find.text('Daftar Akun Peneliti'), findsOneWidget);
    expect(find.text('Masyarakat Umum'), findsNothing);
    expect(find.text('Admin'), findsNothing);
  });
}
