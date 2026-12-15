import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/konstanta.dart';
import 'core/tema/tema.dart';
import 'screens/auth/login.dart';
import 'screens/menu_utama.dart';
import 'screens/setup_supabase.dart';
import 'screens/splash.dart';
import 'services/auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }

  runApp(const CytoMalApp());
}

/// Entry point aplikasi CytoMal — Intelligent Malaria Detection.
class CytoMalApp extends StatelessWidget {
  const CytoMalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AppConfig.isSupabaseConfigured
          ? const SplashScreen(next: AuthGate())
          : const SetupRequiredScreen(),
    );
  }
}

/// Menentukan halaman berdasarkan status sesi autentikasi.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: AuthService.authChanges,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? AuthService.currentSession;
        return session == null ? const LoginScreen() : const MainShell();
      },
    );
  }
}
