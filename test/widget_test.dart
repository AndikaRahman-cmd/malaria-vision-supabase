import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malaria_vision_lab/core/theme/app_theme.dart';
import 'package:malaria_vision_lab/screens/auth/login_screen.dart';
import 'package:malaria_vision_lab/screens/auth/register_screen.dart';
import 'package:malaria_vision_lab/screens/main/main_shell.dart';
import 'package:malaria_vision_lab/screens/setup_required_screen.dart';
import 'package:malaria_vision_lab/services/dummy_store.dart';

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

  testWidgets(
    'MainShell memiliki tepat 3 item Bottom Navigation Bar dan ikon Profil di Home',
    (tester) async {
      DummyStore.signIn('peneliti@cytomal.app', '123456');
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainShell()),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Deteksi'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Artikel'), findsNothing);
      expect(find.text('Akun'), findsNothing);
      expect(
        find.bySemanticsLabel('Buka Profil dan Pengaturan Akun'),
        findsOneWidget,
      );
    },
  );
}
