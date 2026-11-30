import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_config.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main/main_shell.dart';
import 'screens/setup_required_screen.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/dummy_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!AppConfig.useDummyData && AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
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
      home: (AppConfig.useDummyData || AppConfig.isSupabaseConfigured)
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
    if (AppConfig.useDummyData) {
      return ValueListenableBuilder<bool>(
        valueListenable: DummyStore.loggedIn,
        builder: (context, loggedIn, _) =>
            loggedIn ? const MainShell() : const LoginScreen(),
      );
    }
    return StreamBuilder<AuthState>(
      stream: AuthService.authChanges,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? AuthService.currentSession;
        return session == null ? const LoginScreen() : const MainShell();
      },
    );
  }
}
