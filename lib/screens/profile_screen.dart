import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../models/scan_record.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'auth/auth_layout.dart';

/// Profil: edit nama/peran, ganti password, URL backend, tentang, logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserProfile? _profile;
  bool _backendOnline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await AuthService.fetchProfile();
    final online = await ApiService.isOnline();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _backendOnline = online;
    });
  }

  Future<void> _editProfile() async {
    final nameCtrl = TextEditingController(text: _profile?.fullName ?? '');
    var role = AppConfig.roles.contains(_profile?.role)
        ? _profile!.role
        : AppConfig.roles.first;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Edit Profil', style: AppTheme.titleMedium),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: appInputDecoration('Nama lengkap'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: appInputDecoration('Peran'),
                items: AppConfig.roles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => setLocal(() => role = v ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || nameCtrl.text.trim().length < 2) return;
    try {
      await AuthService.updateProfile(fullName: nameCtrl.text, role: role);
      await _load();
      if (mounted) showSnack(context, 'Profil diperbarui');
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    }
  }

  Future<void> _changePassword() async {
    final ctrl = TextEditingController();
    final pass = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti Password', style: AppTheme.titleMedium),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: appInputDecoration('Password baru (min. 6 karakter)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (pass == null) return;
    if (validatePassword(pass) != null) {
      if (mounted)
        showSnack(context, 'Password minimal 6 karakter', error: true);
      return;
    }
    try {
      await AuthService.updatePassword(pass);
      if (mounted) showSnack(context, 'Password berhasil diganti');
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) await AuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?.fullName ?? '';
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: const Text('Profil', style: AppTheme.titleMedium),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.borderHairline, height: 1),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const DummyModeBanner(),
            AppCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.primaryTealLight,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? 'Pengguna' : name,
                          style: AppTheme.titleLarge,
                        ),
                        Text(
                          AuthService.currentEmail ?? '',
                          style: AppTheme.bodyRegular,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _profile?.role ?? '',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryTeal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _editProfile,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const SectionLabel('Akun'),
            _menu(Icons.lock_outline, 'Ganti password', _changePassword),
            const SizedBox(height: 16),
            const SectionLabel('Server analisis'),
            _menu(
              Icons.dns_outlined,
              'URL server backend',
              () async {
                await showServerUrlDialog(context);
                _load();
              },
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _backendOnline
                      ? AppTheme.statusUninfectedBg
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _backendOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _backendOnline
                        ? AppTheme.statusUninfected
                        : AppTheme.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const SectionLabel('Tentang'),
            _menu(Icons.info_outline, 'Tentang riset & etika', () {
              showModalBottomSheet<void>(
                context: context,
                builder: (_) => const Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Evaluasi Metode Segmentasi Sel pada Klasifikasi Citra Mikroskopis Malaria',
                        style: AppTheme.titleMedium,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'PCD • Kelompok 4 • Dosen: Rangga Pebrianto, M.Kom. • Target: Progresif (SINTA 4)',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Perbandingan B0 (baseline), B1 (Otsu), B2 (Adaptive Gaussian), dan P1 (K-Means Lab) '
                        'dengan fitur handcrafted (bentuk, warna Lab, tekstur GLCM & LBP).',
                        style: AppTheme.bodyRegular,
                      ),
                      SizedBox(height: 12),
                      DisclaimerBanner(),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.statusParasitized,
                side: const BorderSide(color: AppTheme.statusParasitizedBorder),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text(
                'Keluar',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: _logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menu(
    IconData icon,
    String title,
    VoidCallback onTap, {
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppTheme.textSecondary),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: AppTheme.bodyMedium)),
            if (trailing != null) trailing,
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppTheme.textDisabled),
          ],
        ),
      ),
    );
  }
}
