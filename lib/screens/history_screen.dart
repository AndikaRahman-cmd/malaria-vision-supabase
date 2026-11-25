import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../services/scan_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'main/home_screen.dart' show ScanTile;
import 'scan_detail_screen.dart';

enum _Filter { all, parasitized, uninfected }

/// Riwayat scan dengan pencarian, filter, tarik-untuk-refresh, dan geser-untuk-hapus.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<ScanRecord> _all = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    ScanService.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ScanService.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await ScanService.fetchHistory();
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

  List<ScanRecord> get _visible {
    final q = _query.trim().toLowerCase();
    return _all.where((r) {
      if (_filter == _Filter.parasitized && !r.isParasitized) return false;
      if (_filter == _Filter.uninfected && r.isParasitized) return false;
      if (q.isEmpty) return true;
      return (r.sampleCode ?? '').toLowerCase().contains(q) ||
          (r.notes ?? '').toLowerCase().contains(q) ||
          r.method.toLowerCase().contains(q);
    }).toList();
  }

  Future<bool> _confirmDelete(ScanRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus scan ini?'),
        content: const Text(
          'Foto, mask, dan hasil analisis akan dihapus permanen.',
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
      await ScanService.delete(r);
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
        title: const Text('Riwayat Scan', style: AppTheme.titleMedium),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.borderHairline, height: 1),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: appInputDecoration(
                'Cari kode sampel / catatan / metode',
                icon: Icons.search,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [
                for (final f in _Filter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(switch (f) {
                        _Filter.all => 'Semua',
                        _Filter.parasitized => 'Parasitized',
                        _Filter.uninfected => 'Uninfected',
                      }),
                      selected: _filter == f,
                      selectedColor: AppTheme.primaryTealLight,
                      onSelected: (_) => setState(() => _filter = f),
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
                            'Gagal memuat riwayat:\n$_error',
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
                                Icons.inbox_outlined,
                                size: 42,
                                color: AppTheme.textDisabled,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Belum ada data',
                                style: AppTheme.titleMedium,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Hasil scan yang kamu simpan akan muncul di sini.',
                                textAlign: TextAlign.center,
                                style: AppTheme.bodyRegular,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        return Dismissible(
                          key: ValueKey(r.id),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (_) => _confirmDelete(r),
                          onDismissed: (_) => setState(
                            () => _all.removeWhere((x) => x.id == r.id),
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
                          child: ScanTile(
                            record: r,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ScanDetailScreen(record: r),
                              ),
                            ),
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
