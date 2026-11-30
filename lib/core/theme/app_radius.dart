import 'package:flutter/material.dart';

/// Design tokens border radius sesuai DESIGN.md Section 6.1.
class AppRadius {
  AppRadius._();

  static const double badge = 6;
  static const double input = 10;
  static const double button = 12;
  static const double card = 16;
  static const double largeCard = 20;
  static const double modal = 20;
  static const double circular = 999;

  static BorderRadius get badgeRadius => BorderRadius.circular(badge);
  static BorderRadius get inputRadius => BorderRadius.circular(input);
  static BorderRadius get buttonRadius => BorderRadius.circular(button);
  static BorderRadius get cardRadius => BorderRadius.circular(card);
  static BorderRadius get largeCardRadius => BorderRadius.circular(largeCard);
  static BorderRadius get modalRadius => BorderRadius.circular(modal);
  static BorderRadius get circularRadius => BorderRadius.circular(circular);
}
