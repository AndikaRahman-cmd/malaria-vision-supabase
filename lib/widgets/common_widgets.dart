import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../models/scan_record.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Kartu putih dengan border hairline sesuai design system aplikasi.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderHairline),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: box,
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 2),
    child: Text(text.toUpperCase(), style: AppTheme.sectionHeader),
  );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryTeal,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

InputDecoration appInputDecoration(
  String label, {
  IconData? icon,
  Widget? suffix,
}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    labelText: label,
    prefixIcon: icon == null ? null : Icon(icon, size: 19),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: b(AppTheme.borderHairline),
    focusedBorder: b(AppTheme.primaryTeal, 1.6),
    errorBorder: b(AppTheme.statusParasitized),
    focusedErrorBorder: b(AppTheme.statusParasitized, 1.6),
    border: b(AppTheme.borderHairline),
  );
}

/// Pill kecil "Parasitized / Uninfected".
class PredictionChip extends StatelessWidget {
  final bool parasitized;
  const PredictionChip({super.key, required this.parasitized});

  @override
  Widget build(BuildContext context) {
    final c = parasitized
        ? AppTheme.statusParasitized
        : AppTheme.statusUninfected;
    final bg = parasitized
        ? AppTheme.statusParasitizedBg
        : AppTheme.statusUninfectedBg;
    final bd = parasitized
        ? AppTheme.statusParasitizedBorder
        : AppTheme.statusUninfectedBorder;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bd),
      ),
      child: Text(
        parasitized ? 'Parasitized' : 'Uninfected',
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c),
      ),
    );
  }
}

class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.warningAmberBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.warningAmberBorder),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.gavel_outlined, size: 17, color: Color(0xFFB45309)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Aplikasi ini purwarupa riset pengolahan citra digital, bukan alat diagnosis klinis. '
              'Hasil tidak menggantikan pemeriksaan tenaga medis.',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF92400E),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog untuk mengatur URL backend Flask (HP fisik: pakai IP laptop).
Future<void> showServerUrlDialog(BuildContext context) async {
  final controller = TextEditingController(text: await ApiService.getBaseUrl());
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('URL Server Backend', style: AppTheme.titleMedium),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            decoration: appInputDecoration('Contoh: http://192.168.1.15:5000'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Emulator Android: http://10.0.2.2:5000\n'
            'HP fisik: pakai IP laptop (satu WiFi) hasil ipconfig/ifconfig.',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => controller.text = ApiService.defaultBaseUrl,
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () async {
            await ApiService.setBaseUrl(controller.text);
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? AppTheme.statusParasitized
            : AppTheme.textPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

String cleanError(Object e) => e.toString().replaceFirst('Exception: ', '');

/// Gambar milik satu riwayat scan: memori (dummy), URL Storage (Supabase), atau placeholder.
class RecordImage extends StatelessWidget {
  final ScanRecord record;
  final bool mask;
  final BoxFit fit;
  final double iconSize;

  const RecordImage({
    super.key,
    required this.record,
    this.mask = false,
    this.fit = BoxFit.cover,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    // Tanpa foto (mis. data contoh): tampilkan ilustrasi sel sederhana.
    final placeholder = Container(
      decoration: BoxDecoration(
        gradient: mask
            ? const RadialGradient(
                colors: [
                  Colors.white,
                  Colors.white,
                  Color(0xFF090D16),
                  Color(0xFF090D16),
                ],
                stops: [0, 0.42, 0.44, 1],
              )
            : RadialGradient(
                colors: record.isParasitized
                    ? const [
                        Color(0xFF7E22CE),
                        Color(0xFFD8A7E8),
                        Color(0xFFF1D4EE),
                        Color(0xFF2B1233),
                      ]
                    : const [
                        Color(0xFFE9B7D4),
                        Color(0xFFE9B7D4),
                        Color(0xFFF5DBE9),
                        Color(0xFF2B1233),
                      ],
                stops: record.isParasitized
                    ? const [0.1, 0.34, 0.5, 0.56]
                    : const [0, 0.46, 0.54, 0.6],
              ),
      ),
    );
    final bytes = mask ? record.maskBytes : record.imageBytes;
    if (bytes != null) return Image.memory(bytes, fit: fit);
    final url = mask ? record.maskUrl : record.imageUrl;
    if (url == null) return placeholder;
    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

/// Penanda kecil bahwa aplikasi berjalan dengan data dummy.
class DummyModeBanner extends StatelessWidget {
  const DummyModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.useDummyData) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primaryTealLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.science_outlined,
            size: 16,
            color: AppTheme.primaryTealDark,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mode data dummy aktif: akun & riwayat tersimpan sementara di HP, backend belum dipakai.',
              style: TextStyle(
                fontSize: 10.5,
                color: AppTheme.primaryTealDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
