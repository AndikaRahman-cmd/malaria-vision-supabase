import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malaria_vision_lab/core/constants/app_constants.dart';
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

  testWidgets('LoginScreen menampilkan form masuk dan akses demo 2 peran', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
    );
    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Alamat Email'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Masyarakat'), findsOneWidget);
    expect(find.text('Peneliti'), findsOneWidget);
  });

  testWidgets('RegisterScreen hanya menyediakan 2 peran (tanpa Admin)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const RegisterScreen()),
    );
    expect(find.text(AppConstants.rolePublic), findsOneWidget);
    expect(find.text(AppConstants.roleResearcher), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
  });

  testWidgets(
    'MainShell memiliki 5 item Bottom Navigation Bar sesuai urutan DESIGN.md',
    (tester) async {
      DummyStore.signIn('peneliti@cytomal.app', '123456');
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const MainShell()),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Artikel'), findsOneWidget);
      expect(find.text('Deteksi'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Akun'), findsOneWidget);
    },
  );
}
