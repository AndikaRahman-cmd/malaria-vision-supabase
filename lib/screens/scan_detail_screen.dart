import 'package:flutter/material.dart';

import '../models/scan_record.dart';
import '../services/scan_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Detail satu hasil scan: citra, mask, fitur, waktu proses, catatan.
class ScanDetailScreen extends StatefulWidget {
  final ScanRecord record;
  const ScanDetailScreen({super.key, required this.record});

  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen> {
  late String? _sampleCode = widget.record.sampleCode;
  late String? _notes = widget.record.notes;
  bool _showMask = false;

  Future<void> _editNotes() async {
    final codeCtrl = TextEditingController(text: _sampleCode ?? '');
    final notesCtrl = TextEditingController(text: _notes ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catatan Sampel', style: AppTheme.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: appInputDecoration('Kode sampel / ID pasien'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              maxLines: 4,
              decoration: appInputDecoration('Catatan'),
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
    );
    if (saved != true) return;
    try {
      await ScanService.updateNotes(
        widget.record.id,
        sampleCode: codeCtrl.text,
        notes: notesCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _sampleCode = codeCtrl.text.trim().isEmpty
            ? null
            : codeCtrl.text.trim();
        _notes = notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim();
      });
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus scan ini?'),
        content: const Text('Data akan dihapus permanen.'),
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
    if (ok != true) return;
    try {
      await ScanService.delete(widget.record);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showSnack(context, cleanError(e), error: true);
    }
  }

  Map<String, dynamic> _group(String key) => Map<String, dynamic>.from(
    (widget.record.features[key] as Map?) ?? const {},
  );

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final color = r.isParasitized
        ? AppTheme.statusParasitized
        : AppTheme.statusUninfected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil', style: AppTheme.titleMedium),
        actions: [
          IconButton(
            onPressed: _editNotes,
            icon: const Icon(Icons.edit_note_outlined),
            tooltip: 'Catatan',
          ),
          IconButton(
            onPressed: _delete,
            icon: const Icon(
              Icons.delete_outline,
              color: AppTheme.statusParasitized,
            ),
            tooltip: 'Hapus',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                color: AppTheme.viewportBg,
                child: InteractiveViewer(
                  maxScale: 4,
                  child: RecordImage(
                    record: r,
                    mask: _showMask,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Citra asli')),
                ButtonSegment(value: true, label: Text('Mask')),
              ],
              selected: {_showMask},
              onSelectionChanged: (s) => setState(() => _showMask = s.first),
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PredictionChip(parasitized: r.isParasitized),
                    const SizedBox(height: 8),
                    Text(
                      r.isParasitized ? 'Parasitized (+1)' : 'Uninfected (0)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${r.method.toUpperCase()} • ${r.classifier.toUpperCase()} • ${formatDateTime(r.createdAt)}',
                      style: AppTheme.metricLabel,
                    ),
                  ],
                ),
                Text(
                  '${r.confidence.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: color,
                    fontFeatures: AppTheme.tabularFeature,
                  ),
                ),
              ],
            ),
          ),
          if (!r.isProductionModel) ...[
            const SizedBox(height: 8),
            const _HeuristicNote(),
          ],
          const SizedBox(height: 14),
          const SectionLabel('Sampel'),
          AppCard(
            onTap: _editNotes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv('Kode sampel', _sampleCode ?? '—'),
                const SizedBox(height: 6),
                Text(
                  _notes ?? 'Ketuk untuk menambah catatan.',
                  style: AppTheme.bodyRegular,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SectionLabel('Status segmentasi'),
          AppCard(child: Text(r.maskStatus ?? '—', style: AppTheme.bodyMedium)),
          const SizedBox(height: 14),
          _featureCard('Bentuk', _group('shape')),
          _featureCard('Warna', _group('color')),
          _featureCard('Tekstur', _group('texture')),
          _featureCard('Waktu proses (ms)', r.timing),
          const SizedBox(height: 6),
          const DisclaimerBanner(),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(k, style: AppTheme.metricLabel),
      Text(v, style: AppTheme.metricValue),
    ],
  );

  Widget _featureCard(String title, Map<String, dynamic> data) {
    if (data.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(title),
          AppCard(
            child: Column(
              children: data.entries.map((e) {
                final v = e.value;
                final text = v is num
                    ? (v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(3))
                    : v.toString();
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: _kv(e.key, text),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeuristicNote extends StatelessWidget {
  const _HeuristicNote();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Prediksi dibuat dengan mode heuristik (model .pkl belum dimuat di backend).',
      style: TextStyle(fontSize: 11, color: AppTheme.warningAmber),
    );
  }
}
