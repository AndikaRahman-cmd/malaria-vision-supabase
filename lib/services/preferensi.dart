import 'package:shared_preferences/shared_preferences.dart';

/// Preferensi aplikasi lokal yang dibaca/ditulis bersama oleh Pengaturan & fitur terkait.
class AppPreferences {
  AppPreferences._();

  static const String _notifPrefKey = 'pref_analysis_notifications';
  static const String _anonymizeExportPrefKey = 'pref_private_metadata';

  static Future<bool> isAnalysisNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notifPrefKey) ?? true;
  }

  static Future<void> setAnalysisNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifPrefKey, enabled);
  }

  static Future<bool> isAnonymizeExportEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_anonymizeExportPrefKey) ?? false;
  }

  static Future<void> setAnonymizeExportEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_anonymizeExportPrefKey, enabled);
  }
}
