import 'package:flutter/material.dart';

import '../core/konstanta.dart';
import '../core/tema/tema.dart';
import '../services/api.dart';
import '../services/preferensi.dart';
import '../widgets/komponen.dart';
import '../widgets/widget_riset.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _anonymizeExport = false;
  String _serverUrl = '';
  ApiHealthInfo? _healthInfo;
  bool _loading = true;

  bool get _serverOnline => _healthInfo?.online ?? false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final notif = await AppPreferences.isAnalysisNotificationsEnabled();
    final anon = await AppPreferences.isAnonymizeExportEnabled();
    final url = await ApiService.getBaseUrl();
    final health = await ApiService.fetchHealth();
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = notif;
      _anonymizeExport = anon;
      _serverUrl = url;
      _healthInfo = health;
      _loading = false;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    await AppPreferences.setAnalysisNotificationsEnabled(value);
  }

  Future<void> _toggleAnonymize(bool value) async {
    setState(() => _anonymizeExport = value);
    await AppPreferences.setAnonymizeExportEnabled(value);
  }

  String _formatBestParams(Map<String, dynamic> params) {
    if (params.isEmpty) return 'kernel=linear, C=10';
    return params.entries.map((e) => '${e.key}=${e.value}').join(', ');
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
                    'Spesifikasi Model Riset (Model Card)',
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
                        KeyValueRow(
                          label: 'Pipeline',
                          value: _healthInfo?.pipeline ??
                              'P1 (K-Means CIE Lab + Morfologi) + SVM',
                          showColon: true,
                        ),
                        const SizedBox(height: 6),
                        KeyValueRow(
                          label: 'Fitur Handcrafted',
                          value:
                              '${_healthInfo?.nFeatures ?? 46} fitur (Warna, GLCM, LBP, Bentuk)',
                          showColon: true,
                        ),
                        const SizedBox(height: 6),
                        KeyValueRow(
                          label: 'Hyperparameter',
                          value: _formatBestParams(
                            _healthInfo?.bestParams ?? const {},
                          ),
                          showColon: true,
                        ),
                        const SizedBox(height: 6),
                        KeyValueRow(
                          label: 'Kelas Target',
                          value: (_healthInfo?.classes ??
                                  const ['Uninfected', 'Parasitized'])
                              .join(' vs '),
                          showColon: true,
                        ),
                        const SizedBox(height: 6),
                        KeyValueRow(
                          label: 'scikit-learn (Train / Runtime)',
                          value: _serverOnline
                              ? '${_healthInfo?.trainedVersions['sklearn'] ?? '-'} / ${_healthInfo?.runtimeSklearnVersion ?? '-'}'
                              : 'Hubungkan server untuk cek versi',
                          showColon: true,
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
