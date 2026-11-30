import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../services/auth_service.dart';
import '../services/scan_service.dart';
import '../shared/components/app_components.dart';
import 'scan_detail_screen.dart';

enum _HistoryFilter { all, parasitized, uninfected }

/// Halaman Riwayat Deteksi sesuai DESIGN.md 9.8.
class HistoryScreen extends StatefulWidget {
  final VoidCallback? onStartDetection;
  const HistoryScreen({super.key, this.onStartDetection});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  _HistoryFilter _filter = _HistoryFilter.all;
  List<ScanRecord> _items = [];
  UserProfile? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    ScanService.revision.addListener(_load);
    AuthService.profileRevision.addListener(_load);
  }

  @override
  void dispose() {
    ScanService.revision.removeListener(_load);
    AuthService.profileRevision.removeListener(_load);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<dynamic>([
        ScanService.fetchHistory(),
        AuthService.fetchProfile(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0] as List<ScanRecord>;
        _profile = results[1] as UserProfile?;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<ScanRecord> get _visible {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((r) {
      if (_filter == _HistoryFilter.parasitized && !r.isParasitized) {
        return false;
      }
      if (_filter == _HistoryFilter.uninfected && r.isParasitized) {
        return false;
      }
      if (q.isEmpty) return true;
      return (r.sampleCode ?? '').toLowerCase().contains(q) ||
          (r.notes ?? '').toLowerCase().contains(q) ||
          r.prediction.toLowerCase().contains(q) ||
          r.method.toLowerCase().contains(q);
    }).toList();
  }

  Future<bool> _confirmAndDelete(ScanRecord r) async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Hapus Riwayat Deteksi?',
      message:
          'Data pemeriksaan ${r.sampleCode ?? 'ini'} akan dihapus secara permanen dari riwayat Anda.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok) return false;
    try {
      await ScanService.delete(r);
      if (mounted) {
        showAppSnackBar(
          context,
          'Riwayat deteksi berhasil dihapus.',
          isSuccess: true,
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal menghapus riwayat: $e', isError: true);
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isResearcher = _profile?.isResearcher ?? false;
    final list = _visible;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Riwayat Deteksi')),
      body: SafeArea(
        child: _loading
            ? const AppLoadingState(title: 'Memuat riwayat deteksi...')
            : _error != null
            ? AppEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Gagal Memuat Riwayat',
                subtitle: _error!,
                actionLabel: 'Coba Lagi',
                onAction: _load,
              )
            : RefreshIndicator(
                color: AppColors.primaryBlue,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageHorizontal,
                    AppSpacing.sm,
                    AppSpacing.pageHorizontal,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    // Search bar
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari kode sampel atau catatan...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.circularRadius,
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.circularRadius,
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Filter chips
                    Row(
                      children: [
                        _FilterPill(
                          label: 'Semua (${_items.length})',
                          selected: _filter == _HistoryFilter.all,
                          onTap: () =>
                              setState(() => _filter = _HistoryFilter.all),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _FilterPill(
                          label: 'Terindikasi',
                          selected: _filter == _HistoryFilter.parasitized,
                          onTap: () => setState(
                            () => _filter = _HistoryFilter.parasitized,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _FilterPill(
                          label: 'Tidak Terdeteksi',
                          selected: _filter == _HistoryFilter.uninfected,
                          onTap: () => setState(
                            () => _filter = _HistoryFilter.uninfected,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (list.isEmpty)
                      AppEmptyState(
                        icon: Icons.history_rounded,
                        title: _items.isEmpty
                            ? 'Belum Ada Riwayat Deteksi'
                            : 'Tidak Ada Hasil yang Cocok',
                        subtitle: _items.isEmpty
                            ? 'Hasil analisis citra mikroskopis yang Anda simpan akan muncul di sini.'
                            : 'Coba ubah filter atau kata kunci pencarian Anda.',
                        actionLabel: _items.isEmpty
                            ? 'Mulai Deteksi'
                            : 'Reset Filter',
                        onAction: _items.isEmpty
                            ? widget.onStartDetection
                            : () {
                                _searchCtrl.clear();
                                setState(() => _filter = _HistoryFilter.all);
                              },
                      )
                    else
                      ...list.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Dismissible(
                            key: ValueKey(r.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (_) => _confirmAndDelete(r),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppColors.danger,
                                borderRadius: AppRadius.cardRadius,
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.surface,
                              ),
                            ),
                            child: AppCard(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ScanDetailScreen(
                                    record: r,
                                    isResearcher: isResearcher,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.all(AppSpacing.md + 2),
                              child: Row(
                                children: [
                                  RecordImage(
                                    bytes: r.imageBytes,
                                    url: r.imageUrl,
                                    isParasitized: r.isParasitized,
                                    width: 60,
                                    height: 60,
                                    radius: AppRadius.button,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                r.sampleCode ??
                                                    'Sampel Tanpa Kode',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles
                                                    .bodySemiBold
                                                    .copyWith(
                                                      color: AppColors.deepNavy,
                                                    ),
                                              ),
                                            ),
                                            Text(
                                              '${r.confidence.toStringAsFixed(1)}%',
                                              style: AppTextStyles.label
                                                  .copyWith(
                                                    color:
                                                        AppColors.primaryBlue,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        r.isParasitized
                                            ? AppStatusBadge.parasitized(
                                                technical: isResearcher,
                                              )
                                            : AppStatusBadge.uninfected(
                                                technical: isResearcher,
                                              ),
                                        const SizedBox(height: 6),
                                        Text(
                                          isResearcher
                                              ? '${r.method.toUpperCase()} • ${r.classifier.toUpperCase()} • ${formatDateTime(r.createdAt)}'
                                              : formatDateTime(r.createdAt),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.small,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.circularRadius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlue : AppColors.surface,
            borderRadius: AppRadius.circularRadius,
            border: Border.all(
              color: selected ? AppColors.primaryBlue : AppColors.border,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small.copyWith(
              color: selected ? AppColors.surface : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
