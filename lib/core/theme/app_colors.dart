import 'package:flutter/material.dart';

/// Design tokens warna resmi sesuai DESIGN.md — Primary Palette: Clinical Blue.
class AppColors {
  AppColors._();

  // 3.1 Primary Palette — Clinical Blue
  static const Color primaryBlue = Color(0xFF356B9A);
  static const Color deepNavy = Color(0xFF203D59);
  static const Color secondaryBlue = Color(0xFF527FA5);
  static const Color softBlue = Color(0xFF91B8D6);
  static const Color blueTint = Color(0xFFEAF2F8);

  // 3.2 Neutral Palette
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF263747);
  static const Color textSecondary = Color(0xFF718096);
  static const Color textMuted = Color(0xFF9AA7B3);
  static const Color border = Color(0xFFE3E9EF);

  // 3.3 Semantic Colors
  static const Color success = Color(0xFF27845B);
  static const Color successTint = Color(0xFFE9F5EF);

  static const Color warning = Color(0xFFD69A35);
  static const Color warningTint = Color(0xFFFDF5E6);

  static const Color danger = Color(0xFFC65B5B);
  static const Color dangerTint = Color(0xFFFBECEC);

  static const Color info = Color(0xFF4389B9);
  static const Color infoTint = Color(0xFFEBF4FA);
}
