import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import '../shared/components/app_components.dart';
import '../shared/widgets/app_icons.dart';

class _OnboardingSlide {
  final ClinicalArtType art;
  final String badge;
  final String title;
  final String description;

  const _OnboardingSlide({
    required this.art,
    required this.badge,
    required this.title,
    required this.description,
  });
}

class OnboardingScreen extends StatefulWidget {
  final Widget next;
  const OnboardingScreen({super.key, required this.next});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageCtrl = PageController();
  int _index = 0;

  static const _slides = [
    _OnboardingSlide(
      art: ClinicalArtType.microscopeScan,
      badge: 'Analisis AI',
      title: 'Analisis Citra Malaria Berbasis AI',
      description:
          'CytoMal membantu peneliti menganalisis citra mikroskopis sel darah merah dengan model AI terlatih secara cepat dan terstruktur.',
    ),
    _OnboardingSlide(
      art: ClinicalArtType.cellAnalysis,
      badge: 'Unggah & Verifikasi',
      title: 'Unggah Citra Mikroskopis Terkendali',
      description:
          'Unggah gambar dari galeri atau kamera, periksa kualitas citra terlebih dahulu, lalu konfirmasi sebelum menjalankan analisis.',
    ),
    _OnboardingSlide(
      art: ClinicalArtType.labReport,
      badge: 'Dokumentasi Riset',
      title: 'Dokumentasi & Ekspor Hasil Penelitian',
      description:
          'Catat pengamatan ilmiah, tinjau parameter teknis, dan ekspor laporan. Hasil AI bersifat pendukung riset, bukan diagnosis medis definitif.',
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding_v1', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => widget.next),
    );
  }

  void _nextPage() {
    if (_index < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('Lewati'),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClinicalIllustration(
                          type: s.art,
                          width: 210,
                          height: 165,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        AppStatusBadge.info(s.badge),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h2.copyWith(
                            color: AppColors.deepNavy,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          s.description,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primaryBlue : AppColors.border,
                      borderRadius: AppRadius.circularRadius,
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppPrimaryButton(
                label: isLast ? 'Mulai Sekarang' : 'Lanjut',
                onPressed: _nextPage,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
