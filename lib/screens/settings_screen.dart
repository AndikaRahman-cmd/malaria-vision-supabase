import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../services/api_service.dart';
import '../shared/components/app_components.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _notifPrefKey = 'pref_analysis_notifications';
  static const _autoSavePrefKey = 'pref_private_metadata';

  bool _notificationsEnabled = true;
  bool _anonymizeExport = false;
  String _serverUrl = '';
  bool _serverOnline = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final url = await ApiService.getBaseUrl();
    final online = await ApiService.isOnline();
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = prefs.getBool(_notifPrefKey) ?? true;
      _anonymizeExport = prefs.getBool(_autoSavePrefKey) ?? false;
      _serverUrl = url;
      _serverOnline = online;
      _loading = false;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifPrefKey, value);
  }

  Future<void> _toggleAnonymize(bool value) async {
    setState(() => _anonymizeExport = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoSavePrefKey, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pengaturan'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoadingState(title: 'Memuat pengaturan...')
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxxl,
                ),
                children: [
                  Text(
                    'Preferensi Akun & Notifikasi',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile(
                          value: _notificationsEnabled,
                          activeThumbColor: AppColors.primaryBlue,
                          title: Text(
                            'Notifikasi Hasil Analisis',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.deepNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Tampilkan pemberitahuan saat pemrosesan citra selesai.',
                            style: AppTextStyles.small,
                          ),
                          onChanged: _toggleNotifications,
                        ),
                        const Divider(height: 1, color: AppColors.border),
                        SwitchListTile(
                          value: _anonymizeExport,
                          activeThumbColor: AppColors.primaryBlue,
                          title: Text(
                            'Anonimkan Metadata Ekspor',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.deepNavy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Sembunyikan informasi identitas akun pada laporan ekspor.',
                            style: AppTextStyles.small,
                          ),
                          onChanged: _toggleAnonymize,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  Text(
                    'Koneksi Server AI',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    onTap: () => showServerUrlDialog(context, onSaved: _load),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.blueTint,
                            borderRadius: AppRadius.inputRadius,
                          ),
                          child: const Icon(
                            Icons.dns_outlined,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'URL Server Backend',
                                style: AppTextStyles.bodySemiBold.copyWith(
                                  color: AppColors.deepNavy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _serverUrl,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.small,
                              ),
                            ],
                          ),
                        ),
                        AppStatusBadge(
                          label: _serverOnline ? 'Online' : 'Offline',
                          color: _serverOnline
                              ? AppColors.success
                              : AppColors.textSecondary,
                          backgroundColor: _serverOnline
                              ? AppColors.successTint
                              : AppColors.background,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  Text(
                    'Informasi Aplikasi',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppConstants.appName,
                              style: AppTextStyles.bodySemiBold.copyWith(
                                color: AppColors.deepNavy,
                              ),
                            ),
                            Text(
                              'v${AppConstants.appVersion}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          AppConstants.dataPrivacyNotice,
                          style: AppTextStyles.caption.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
