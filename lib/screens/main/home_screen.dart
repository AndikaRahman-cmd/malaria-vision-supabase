import 'package:flutter/material.dart';

import '../../models/scan_record.dart';
import '../../services/auth_service.dart';
import '../../services/scan_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../compare_screen.dart';
import '../scan_detail_screen.dart';

/// Dashboard: sapaan, statistik, aksi cepat, dan scan terakhir.
class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenScan;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenPatients;

  const HomeScreen({
    super.key,
    required this.onOpenScan,
    required this.onOpenHistory,
    required this.onOpenPatients,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserProfile? _profile;
  List<Map<String, dynamic>> _stats = [];
  List<ScanRecord> _recent = [];
  bool _loading = true;
  String? _error;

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
      final results = await Future.wait([
        AuthService.fetchProfile(),
        ScanService.fetchStatsRows(),
        ScanService.fetchHistory(limit: 3),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0] as UserProfile?;
        _stats = results[1] as List<Map<String, dynamic>>;
        _recent = results[2] as List<ScanRecord>;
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

  int _count(bool Function(Map<String, dynamic>) test) =>
      _stats.where(test).length;

  @override
  Widget build(BuildContext context) {
    final total = _stats.length;
    final parasit = _count(
      (r) => r['prediction'].toString().toLowerCase() == 'parasitized',
    );
    final uninf = total - parasit;
    final firstName = (_profile?.fullName ?? '').split(' ').first;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: const Text('Beranda', style: AppTheme.titleMedium),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.borderHairline, height: 1),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              firstName.isEmpty ? 'Halo!' : 'Halo, $firstName 👋',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _profile == null
                  ? 'Siap menganalisis apusan darah hari ini?'
                  : '${_profile!.role} • MalariaVision Lab',
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Text(
                    'Gagal memuat data: $_error\nPastikan SQL schema sudah dijalankan di Supabase.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.statusParasitized,
                    ),
                  ),
                ),
              ),

            const DummyModeBanner(),

            // Statistik
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Total Scan',
                    value: '$total',
                    color: AppTheme.primaryTeal,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    label: 'Parasitized',
                    value: '$parasit',
                    color: AppTheme.statusParasitized,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    label: 'Uninfected',
                    value: '$uninf',
                    color: AppTheme.statusUninfected,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Aksi cepat
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.add_a_photo_outlined,
                    title: 'Scan Baru',
                    subtitle: 'Foto / galeri',
                    onTap: widget.onOpenScan,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.compare_outlined,
                    title: 'Bandingkan',
                    subtitle: 'B0 • B1 • B2 • P1',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CompareScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppCard(
              onTap: widget.onOpenPatients,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTealLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.people_outline,
                      size: 20,
                      color: AppTheme.primaryTeal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Data Pasien', style: AppTheme.titleMedium),
                        Text(
                          'Tambah • Lihat • Ubah • Hapus',
                          style: AppTheme.metricLabel,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppTheme.textDisabled),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (total > 0) ...[
              const SectionLabel('Penggunaan Metode Segmentasi'),
              AppCard(child: _MethodUsage(stats: _stats)),
              const SizedBox(height: 18),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionLabel('Scan Terakhir'),
                TextButton(
                  onPressed: widget.onOpenHistory,
                  child: const Text('Lihat semua'),
                ),
              ],
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_recent.isEmpty)
              const AppCard(
                child: Text(
                  'Belum ada riwayat. Mulai dari tab Scan, analisis satu citra, lalu simpan hasilnya.',
                  style: AppTheme.bodyRegular,
                ),
              )
            else
              ..._recent.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ScanTile(
                    record: r,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ScanDetailScreen(record: r),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: AppTheme.tabularFeature,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTheme.metricLabel),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryTealLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppTheme.primaryTeal),
          ),
          const SizedBox(height: 10),
          Text(title, style: AppTheme.titleMedium),
          Text(subtitle, style: AppTheme.metricLabel),
        ],
      ),
    );
  }
}

class _MethodUsage extends StatelessWidget {
  final List<Map<String, dynamic>> stats;
  const _MethodUsage({required this.stats});

  @override
  Widget build(BuildContext context) {
    const methods = ['b0', 'b1', 'b2', 'p1'];
    final counts = {
      for (final m in methods) m: stats.where((r) => r['method'] == m).length,
    };
    final maxVal = counts.values.fold<int>(1, (a, b) => b > a ? b : a);

    return Column(
      children: methods.map((m) {
        final c = counts[m]!;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(m.toUpperCase(), style: AppTheme.tabularMono),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: c / maxVal,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      m == 'p1' ? AppTheme.primaryTeal : AppTheme.textDisabled,
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 30,
                child: Text(
                  '$c',
                  textAlign: TextAlign.right,
                  style: AppTheme.metricValue,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Baris riwayat scan (dipakai Beranda & Riwayat).
class ScanTile extends StatelessWidget {
  final ScanRecord record;
  final VoidCallback onTap;
  const ScanTile({super.key, required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 56,
              height: 56,
              color: AppTheme.viewportBg,
              child: RecordImage(record: record, iconSize: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PredictionChip(parasitized: record.isParasitized),
                    const SizedBox(width: 6),
                    Text(
                      '${record.confidence.toStringAsFixed(1)}%',
                      style: AppTheme.metricValue,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  record.sampleCode ?? 'Tanpa kode sampel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.bodyMedium,
                ),
                Text(
                  '${record.method.toUpperCase()} • ${record.classifier.toUpperCase()} • ${formatDateTime(record.createdAt)}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppTheme.textDisabled),
        ],
      ),
    );
  }
}
