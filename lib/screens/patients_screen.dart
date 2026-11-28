import 'package:flutter/material.dart';

import '../models/patient.dart';
import '../models/scan_record.dart' show formatDateTime;
import '../services/patient_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'patient_form_screen.dart';

/// Daftar pasien = halaman utama CRUD.
///   Create : tombol "Tambah Pasien"  -> PatientFormScreen()
///   Read   : daftar + pencarian di halaman ini
///   Update : ketuk satu pasien       -> PatientFormScreen(patient: p)
///   Delete : geser ke kiri (atau ikon sampah di form)
class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  List<Patient> _all = [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    PatientService.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    PatientService.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await PatientService.fetchAll();
      if (!mounted) return;
      setState(() {
        _all = data;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = cleanError(e);
        _loading = false;
      });
    }
  }

  List<Patient> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    return _all
        .where(
          (p) =>
              p.fullName.toLowerCase().contains(q) ||
              p.medicalRecordNo.toLowerCase().contains(q),
        )
        .toList();
  }

  void _openForm([Patient? patient]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PatientFormScreen(patient: patient)),
    );
  }

  Future<bool> _confirmDelete(Patient p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus pasien ini?'),
        content: Text(
          '${p.fullName} (${p.medicalRecordNo}) akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppTheme.statusParasitized),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return false;
    try {
      await PatientService.delete(p.id);
      if (mounted) showSnack(context, 'Pasien dihapus');
      return true;
    } catch (e) {
      if (mounted)
        showSnack(context, 'Gagal menghapus: ${cleanError(e)}', error: true);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: const Text('Data Pasien', style: AppTheme.titleMedium),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.borderHairline, height: 1),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppTheme.primaryTeal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text(
          'Tambah Pasien',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: appInputDecoration(
                'Cari nama / nomor RM',
                icon: Icons.search,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.touch_app_outlined,
                  size: 14,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${_all.length} pasien • Ketuk untuk ubah • Geser ke kiri untuk hapus',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Gagal memuat data pasien:\n$_error\n\nPastikan schema.sql (tabel patients) sudah dijalankan.',
                            style: AppTheme.bodyRegular,
                          ),
                        ),
                      ],
                    )
                  : list.isEmpty
                  ? ListView(
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(40),
                          child: Column(
                            children: [
                              Icon(
                                Icons.people_outline,
                                size: 42,
                                color: AppTheme.textDisabled,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Belum ada pasien',
                                style: AppTheme.titleMedium,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Ketuk "Tambah Pasien" untuk membuat data pertama.',
                                textAlign: TextAlign.center,
                                style: AppTheme.bodyRegular,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final p = list[i];
                        return Dismissible(
                          key: ValueKey(p.id),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) => _confirmDelete(p),
                          onDismissed: (_) => setState(
                            () => _all.removeWhere((x) => x.id == p.id),
                          ),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: AppTheme.statusParasitizedBg,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              color: AppTheme.statusParasitized,
                            ),
                          ),
                          child: _PatientTile(
                            patient: p,
                            onTap: () => _openForm(p),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientTile extends StatelessWidget {
  final Patient patient;
  final VoidCallback onTap;
  const _PatientTile({required this.patient, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final initial = patient.fullName.isEmpty
        ? '?'
        : patient.fullName.substring(0, 1).toUpperCase();
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primaryTealLight,
            child: Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.primaryTeal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${patient.medicalRecordNo} • ${patient.age} th • ${patient.genderLabel}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
                if (patient.complaint != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    patient.complaint!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  'Dibuat ${formatDateTime(patient.createdAt)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textDisabled,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.edit_outlined,
            size: 18,
            color: AppTheme.textDisabled,
          ),
        ],
      ),
    );
  }
}
