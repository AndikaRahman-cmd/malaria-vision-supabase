import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_config.dart';
import '../services/api_service.dart';
import '../services/dummy_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Jalankan satu citra pada keempat metode (B0/B1/B2/P1) dan bandingkan hasilnya.
/// Ini inti riset: pengaruh metode segmentasi terhadap fitur & klasifikasi.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final _picker = ImagePicker();
  Uint8List? _image;
  Map<String, Map<String, dynamic>>? _results;
  String _classifier = 'svm';
  bool _loading = false;
  bool _usingDummy = false;

  Future<void> _pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _image = bytes;
      _results = null;
    });
    _run();
  }

  Future<void> _run() async {
    if (_image == null) return;
    setState(() => _loading = true);
    try {
      final res = await ApiService.analyzeAllMethods(
        imageBytes: _image!,
        classifier: _classifier,
      );
      if (mounted) {
        setState(() {
          _results = res;
          _usingDummy = false;
        });
      }
    } catch (e) {
      if (mounted && AppConfig.useDummyData) {
        setState(() {
          _results = DummyStore.compareDummy(_classifier);
          _usingDummy = true;
        });
      } else if (mounted) {
        showSnack(
          context,
          'Backend tidak merespons: ${cleanError(e)}',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bandingkan Metode', style: AppTheme.titleMedium),
        actions: [
          IconButton(
            icon: const Icon(Icons.dns_outlined),
            tooltip: 'URL server',
            onPressed: () => showServerUrlDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 180,
                      child: Image.memory(_image!, fit: BoxFit.cover),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'Pilih satu citra sel (sudah di-crop) untuk dianalisis dengan B0, B1, B2, dan P1 sekaligus.',
                      textAlign: TextAlign.center,
                      style: AppTheme.bodyRegular,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text('Foto'),
                        onPressed: _loading
                            ? null
                            : () => _pick(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 16,
                        ),
                        label: const Text('Galeri'),
                        onPressed: _loading
                            ? null
                            : () => _pick(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'svm', label: Text('SVM')),
                      ButtonSegment(value: 'knn', label: Text('KNN')),
                    ],
                    selected: {_classifier},
                    onSelectionChanged: (s) {
                      setState(() => _classifier = s.first);
                      _run();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            ),
          if (_results != null) ...[
            if (_usingDummy)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmberBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.warningAmberBorder),
                ),
                child: const Text(
                  'Backend belum terhubung: angka di bawah adalah DATA DUMMY, bukan hasil analisis citra yang dipilih.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF92400E),
                    height: 1.4,
                  ),
                ),
              ),
            const SectionLabel('Hasil per metode'),
            AppCard(
              padding: EdgeInsets.zero,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowHeight: 38,
                  dataRowMinHeight: 38,
                  dataRowMaxHeight: 44,
                  columnSpacing: 18,
                  columns: const [
                    DataColumn(
                      label: Text('Metode', style: AppTheme.sectionHeader),
                    ),
                    DataColumn(
                      label: Text('Kelas', style: AppTheme.sectionHeader),
                    ),
                    DataColumn(
                      label: Text('Conf.', style: AppTheme.sectionHeader),
                      numeric: true,
                    ),
                    DataColumn(
                      label: Text('Area', style: AppTheme.sectionHeader),
                      numeric: true,
                    ),
                    DataColumn(
                      label: Text('Sirkul.', style: AppTheme.sectionHeader),
                      numeric: true,
                    ),
                    DataColumn(
                      label: Text(
                        'GLCM Kontras',
                        style: AppTheme.sectionHeader,
                      ),
                      numeric: true,
                    ),
                    DataColumn(
                      label: Text('ms', style: AppTheme.sectionHeader),
                      numeric: true,
                    ),
                  ],
                  rows: ['b0', 'b1', 'b2', 'p1'].map((m) {
                    final r = _results![m]!;
                    final f = (r['features'] as Map?) ?? const {};
                    final isP =
                        r['prediction'].toString().toLowerCase() ==
                        'parasitized';
                    String n(dynamic v, [int d = 1]) =>
                        v is num ? v.toStringAsFixed(d) : '-';
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            m == 'p1' ? 'P1 ★' : m.toUpperCase(),
                            style: AppTheme.tabularMono,
                          ),
                        ),
                        DataCell(PredictionChip(parasitized: isP)),
                        DataCell(
                          Text(
                            '${n(r['confidence'])}%',
                            style: AppTheme.metricValue,
                          ),
                        ),
                        DataCell(
                          Text(
                            n((f['shape'] as Map?)?['area'], 0),
                            style: AppTheme.metricValue,
                          ),
                        ),
                        DataCell(
                          Text(
                            n((f['shape'] as Map?)?['circularity'], 3),
                            style: AppTheme.metricValue,
                          ),
                        ),
                        DataCell(
                          Text(
                            n((f['texture'] as Map?)?['glcm_contrast'], 2),
                            style: AppTheme.metricValue,
                          ),
                        ),
                        DataCell(
                          Text(
                            n((r['timing'] as Map?)?['total_ms'], 0),
                            style: AppTheme.metricValue,
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 110,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: ['b0', 'b1', 'b2', 'p1'].map((m) {
                  final b64 = _results![m]!['mask_base64'];
                  final bytes = b64 == null ? null : _decode(b64.toString());
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 84,
                            height: 84,
                            color: AppTheme.viewportBg,
                            child: bytes == null
                                ? null
                                : Image.memory(bytes, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(m.toUpperCase(), style: AppTheme.tabularMono),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const DisclaimerBanner(),
        ],
      ),
    );
  }

  Uint8List? _decode(String b64) {
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }
}
