import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/research_service.dart';
import '../services/scan_service.dart';
import '../shared/components/app_components.dart';
import 'compare_screen.dart';
import 'research_notes_screen.dart';

/// Halaman Profil / Akun bergaya modern clinical (referensi CareSync + DESIGN.md 9.10).
/// Desain seragam untuk kedua peran; fitur khusus Peneliti tampil hanya untuk peran Peneliti.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserProfile? _profile;
  int _totalScans = 0;
  int _infectedScans = 0;
  int _uninfectedScans = 0;
  double _avgConfidence = 0;
  int _researchCount = 0;
  bool _serverOnline = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    ScanService.revision.addListener(_load);
    ResearchService.revision.addListener(_load);
    AuthService.profileRevision.addListener(_load);
  }

  @override
  void dispose() {
    ScanService.revision.removeListener(_load);
    ResearchService.revision.removeListener(_load);
    AuthService.profileRevision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<dynamic>([
        AuthService.fetchProfile(),
        ScanService.fetchStatsRows(),
        ResearchService.fetchAll(),
        ApiService.isOnline(),
      ]);
      if (!mounted) return;
      final rows = results[1] as List<Map<String, dynamic>>;
      var inf = 0;
      var confSum = 0.0;
      for (final r in rows) {
        if ((r['prediction'] ?? '').toString().toLowerCase() == 'parasitized') {
          inf++;
        }
        confSum += (r['confidence'] as num?)?.toDouble() ?? 0;
      }
      setState(() {
        _profile = results[0] as UserProfile?;
        _totalScans = rows.length;
        _infectedScans = inf;
        _uninfectedScans = rows.length - inf;
        _avgConfidence = rows.isEmpty ? 0 : confSum / rows.length;
        _researchCount = (results[2] as List).length;
        _serverOnline = results[3] as bool;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editProfile() async {
    final p = _profile;
    if (p == null) return;
    final nameCtrl = TextEditingController(text: p.fullName);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Profil', style: AppTextStyles.h4),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Lengkap',
            hintText: 'Masukkan nama lengkap Anda',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    await AuthService.updateProfile(
      fullName: nameCtrl.text,
      role: p.normalizedRole,
    );
    if (mounted) {
      showAppSnackBar(context, 'Profil berhasil diperbarui.', isSuccess: true);
    }
  }

  Future<void> _changePassword() async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Kata Sandi', style: AppTextStyles.h4),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Kata Sandi Baru'),
                validator: (v) =>
                    (v ?? '').length < 6 ? 'Minimal 6 karakter.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Konfirmasi Kata Sandi',
                ),
                validator: (v) =>
                    v != passCtrl.text ? 'Kata sandi tidak cocok.' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
            child: const Text('Perbarui'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    try {
      await AuthService.updatePassword(passCtrl.text);
      if (mounted) {
        showAppSnackBar(
          context,
          'Kata sandi berhasil diperbarui.',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Gagal mengubah kata sandi: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _toggleDemoRole() async {
    final p = _profile;
    if (p == null) return;
    final nextRole = p.isResearcher
        ? AppConstants.rolePublic
        : AppConstants.roleResearcher;
    await AuthService.updateProfile(fullName: p.fullName, role: nextRole);
    if (mounted) {
      showAppSnackBar(
        context,
        'Beralih ke tampilan peran $nextRole.',
        isSuccess: true,
      );
    }
  }

  void _showPrivacySheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Privasi & Kebijakan Penyimpanan Data',
                style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppConstants.dataPrivacyNotice,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppPrimaryButton(
                label: 'Saya Mengerti',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      AppConstants.appIconAsset,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        style: AppTextStyles.h3.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      Text(
                        '${AppConstants.appTagline} • v${AppConstants.appVersion}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppConstants.aiDisclaimerFull,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppPrimaryButton(
                label: 'Tutup',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Keluar dari Akun?',
      message:
          'Anda akan keluar dari sesi CytoMal saat ini dan kembali ke halaman masuk.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (!ok) return;
    await AuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final isResearcher = p?.isResearcher ?? false;
    final email = AuthService.currentEmail ?? '-';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Akun & Profil'),
        actions: [
          TextButton(
            onPressed: _editProfile,
            child: const Text('Edit Profil'),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoadingState(title: 'Memuat profil akun...')
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. User Header Card (ala CareSync Profile)
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              p?.initials ?? 'CM',
                              style: AppTextStyles.h4.copyWith(
                                color: AppColors.surface,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p?.fullName.isNotEmpty == true
                                      ? p!.fullName
                                      : 'Pengguna CytoMal',
                                  style: AppTextStyles.h4.copyWith(
                                    color: AppColors.deepNavy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                AppStatusBadge.info(
                                  p?.normalizedRole ?? AppConstants.rolePublic,
                                  icon: isResearcher
                                      ? Icons.biotech_outlined
                                      : Icons.person_outline_rounded,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),

                    // 2. Ringkasan Aktivitas (2x2 Blue Tint metric cards ala CareSync Health Overview!)
                    Text(
                      'Ringkasan Aktivitas',
                      style: AppTextStyles.h4.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: AppSpacing.md,
                      mainAxisSpacing: AppSpacing.md,
                      childAspectRatio: 1.55,
                      children: [
                        _OverviewStatTile(
                          label: 'Total Deteksi',
                          value: '$_totalScans',
                          unit: 'sampel',
                          icon: Icons.science_outlined,
                        ),
                        _OverviewStatTile(
                          label: 'Terindikasi',
                          value: '$_infectedScans',
                          unit: 'sampel',
                          icon: Icons.warning_amber_rounded,
                          valueColor: AppColors.danger,
                        ),
                        _OverviewStatTile(
                          label: 'Tidak Terdeteksi',
                          value: '$_uninfectedScans',
                          unit: 'sampel',
                          icon: Icons.verified_user_outlined,
                          valueColor: AppColors.success,
                        ),
                        isResearcher
                            ? _OverviewStatTile(
                                label: 'Catatan Riset',
                                value: '$_researchCount',
                                unit: 'dokumen',
                                icon: Icons.menu_book_outlined,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const ResearchNotesScreen(),
                                  ),
                                ),
                              )
                            : _OverviewStatTile(
                                label: 'Rata-rata Keyakinan',
                                value: _avgConfidence.toStringAsFixed(0),
                                unit: '%',
                                icon: Icons.insights_outlined,
                              ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),

                    // 3. Menu Pengaturan & Fitur Peran (ala CareSync Profile menu list)
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _AccountMenuRow(
                            icon: Icons.person_outline_rounded,
                            title: 'Edit Profil',
                            subtitle: 'Perbarui nama tampilan akun Anda',
                            onTap: _editProfile,
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _AccountMenuRow(
                            icon: Icons.lock_outline_rounded,
                            title: 'Pengaturan Akun & Kata Sandi',
                            subtitle: 'Ubah kata sandi akun Anda',
                            onTap: _changePassword,
                          ),
                          if (isResearcher) ...[
                            const Divider(height: 1, color: AppColors.border),
                            _AccountMenuRow(
                              icon: Icons.menu_book_outlined,
                              title: 'Dokumentasi Penelitian',
                              subtitle: '$_researchCount catatan riset tersimpan',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ResearchNotesScreen(),
                                ),
                              ),
                            ),
                            const Divider(height: 1, color: AppColors.border),
                            _AccountMenuRow(
                              icon: Icons.layers_outlined,
                              title: 'Bandingkan Metode Segmentasi',
                              subtitle: 'Evaluasi B0, B1, B2 vs P1 K-Means',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const CompareScreen(),
                                ),
                              ),
                            ),
                            const Divider(height: 1, color: AppColors.border),
                            _AccountMenuRow(
                              icon: Icons.dns_outlined,
                              title: 'Server Backend AI',
                              subtitle: _serverOnline
                                  ? 'Terhubung (Online)'
                                  : 'Tidak terhubung (Mode Simulasi)',
                              onTap: () => showServerUrlDialog(
                                context,
                                onSaved: _load,
                              ),
                            ),
                          ],
                          if (AppConfig.useDummyData) ...[
                            const Divider(height: 1, color: AppColors.border),
                            _AccountMenuRow(
                              icon: Icons.swap_horiz_rounded,
                              title: 'Ganti Peran Demo',
                              subtitle: isResearcher
                                  ? 'Beralih ke tampilan Masyarakat Umum'
                                  : 'Beralih ke tampilan Peneliti',
                              onTap: _toggleDemoRole,
                            ),
                          ],
                          const Divider(height: 1, color: AppColors.border),
                          _AccountMenuRow(
                            icon: Icons.privacy_tip_outlined,
                            title: 'Pengaturan Privasi & Data',
                            subtitle: 'Kebijakan penyimpanan & penghapusan data',
                            onTap: _showPrivacySheet,
                          ),
                          const Divider(height: 1, color: AppColors.border),
                          _AccountMenuRow(
                            icon: Icons.info_outline_rounded,
                            title: 'Tentang CytoMal',
                            subtitle: 'Versi ${AppConstants.appVersion} • Informasi AI',
                            onTap: _showAboutSheet,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 4. Outlined Logout Button (ala CareSync Profile bottom Log out)
                    AppOutlinedButton(
                      label: 'Keluar',
                      icon: Icons.logout_rounded,
                      textColor: AppColors.danger,
                      borderColor: AppColors.danger.withValues(alpha: 0.4),
                      onPressed: _confirmLogout,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _OverviewStatTile extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color? valueColor;
  final VoidCallback? onTap;

  const _OverviewStatTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: AppColors.blueTint,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: AppColors.softBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primaryBlue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.deepNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTextStyles.h2.copyWith(
                  color: valueColor ?? AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardRadius,
        child: child,
      ),
    );
  }
}

class _AccountMenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AccountMenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.blueTint,
                borderRadius: AppRadius.inputRadius,
              ),
              child: Icon(icon, size: 19, color: AppColors.primaryBlue),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.deepNavy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.small,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
