import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Ditampilkan bila URL / anon key Supabase belum diisi.
class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.settings_suggest_outlined,
                size: 44,
                color: AppTheme.warningAmber,
              ),
              const SizedBox(height: 14),
              const Text(
                'Supabase belum dikonfigurasi',
                style: AppTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              const Text(
                'Buka file lib/core/app_config.dart lalu isi supabaseUrl dan supabaseAnonKey '
                '(Supabase Dashboard > Project Settings > API).\n\n'
                'Atau jalankan dengan:\n'
                'flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...\n\n'
                'Langkah lengkap ada di SETUP_SUPABASE.md.',
                style: AppTheme.bodyRegular,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
