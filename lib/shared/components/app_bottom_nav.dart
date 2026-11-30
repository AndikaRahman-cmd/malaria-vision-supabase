import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../widgets/app_icons.dart';

/// Bottom Navigation Bar resmi CytoMal dengan 5 item sesuai DESIGN.md Section 8.
/// Urutan wajib: Home → Artikel → Deteksi (+) → History → Akun.
/// Digunakan secara seragam oleh Masyarakat Umum maupun Peneliti.
class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepNavy.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: 70,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Row(
              children: [
                _NavItem(
                  label: 'Home',
                  glyph: LucideGlyph.house,
                  selected: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _NavItem(
                  label: 'Artikel',
                  glyph: LucideGlyph.newspaper,
                  selected: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                // Slot tengah untuk tombol Deteksi (+) yang menonjol
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: currentIndex == 2,
                    label: 'Deteksi Malaria',
                    child: InkWell(
                      onTap: () => onTap(2),
                      borderRadius: AppRadius.cardRadius,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const SizedBox(height: 36),
                          Text(
                            'Deteksi',
                            style: AppTextStyles.small.copyWith(
                              fontWeight: FontWeight.w600,
                              color: currentIndex == 2
                                  ? AppColors.primaryBlue
                                  : AppColors.deepNavy,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ),
                _NavItem(
                  label: 'History',
                  glyph: LucideGlyph.history,
                  selected: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
                _NavItem(
                  label: 'Akun',
                  glyph: LucideGlyph.userRound,
                  selected: currentIndex == 4,
                  onTap: () => onTap(4),
                ),
              ],
            ),

            // Tombol Deteksi (+) menonjol di tengah (DESIGN.md 8.2)
            Positioned(
              top: -16,
              child: Semantics(
                button: true,
                label: 'Mulai Deteksi AI',
                child: GestureDetector(
                  onTap: () => onTap(2),
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 3.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryBlue.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const LucideIcon(
                      LucideGlyph.plus,
                      size: 26,
                      color: AppColors.surface,
                      strokeWidth: 2.4,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final LucideGlyph glyph;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.glyph,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryBlue : AppColors.textSecondary;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.buttonRadius,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Indikator aktif sederhana di atas ikon (DESIGN.md 8.4)
              Container(
                width: 22,
                height: 3,
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryBlue : Colors.transparent,
                  borderRadius: AppRadius.circularRadius,
                ),
              ),
              LucideIcon(
                glyph,
                size: 21,
                color: color,
                strokeWidth: selected ? 2.1 : 1.75,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.small.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
