import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../shared/components/app_components.dart';

/// Layar informasi apabila aplikasi dijalankan dalam mode Supabase tanpa konfigurasi.
class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.warningTint,
                        borderRadius: AppRadius.buttonRadius,
                      ),
                      child: const Icon(
                        Icons.settings_outlined,
                        color: AppColors.warning,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Supabase belum dikonfigurasi',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Tambahkan SUPABASE_URL dan SUPABASE_ANON_KEY melalui --dart-define atau ubah nilai konfigurasi di lib/core/app_config.dart.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
