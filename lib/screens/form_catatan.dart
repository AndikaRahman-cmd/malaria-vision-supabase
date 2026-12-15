import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/tema/tema.dart';
import '../models/catatan.dart';
import '../models/riwayat_scan.dart';
import '../services/catatan_service.dart';
import '../services/riwayat_service.dart';
import '../widgets/komponen.dart';

class ResearchNoteFormScreen extends StatefulWidget {
  final ResearchNote? existing;
  final String? initialScanId;
  final String? initialSampleCode;

  const ResearchNoteFormScreen({
    super.key,
    this.existing,
    this.initialScanId,
    this.initialSampleCode,
  });

  @override
  State<ResearchNoteFormScreen> createState() => _ResearchNoteFormScreenState();
}

class _ResearchNoteFormScreenState extends State<ResearchNoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _methodologyCtrl = TextEditingController();
  final _observationCtrl = TextEditingController();

  static const _categories = [
    'Evaluasi Segmentasi',
    'Validasi Spesifisitas',
    'Eksperimen Klasifier',
    'Catatan Sampel',
  ];

  String _category = _categories.first;
  String? _linkedScanId;
  String? _linkedSampleCode;
  List<ScanRecord> _availableScans = [];
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final n = widget.existing;
    if (n != null) {
      _titleCtrl.text = n.title;
      _summaryCtrl.text = n.summary;
      _methodologyCtrl.text = n.methodology;
      _observationCtrl.text = n.observation;
      _category = _categories.contains(n.category)
          ? n.category
          : _categories.first;
      _linkedScanId = n.linkedScanId;
      _linkedSampleCode = n.linkedSampleCode;
    } else {
      _linkedScanId = widget.initialScanId;
      _linkedSampleCode = widget.initialSampleCode;
    }
    _loadScans();
  }

  Future<void> _loadScans() async {
    final scans = await ScanService.fetchHistory(limit: 30);
    if (!mounted) return;
    setState(() => _availableScans = scans);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _methodologyCtrl.dispose();
    _observationCtrl.dispose();
    super.dispose();
  }

  // [CRUD - CREATE / UPDATE] Simpan catatan baru atau perbarui catatan lama ke Supabase
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        // [CRUD - UPDATE]
        await ResearchService.update(
          id: widget.existing!.id,
          title: _titleCtrl.text,
          category: _category,
          summary: _summaryCtrl.text,
          methodology: _methodologyCtrl.text,
          observation: _observationCtrl.text,
          linkedScanId: _linkedScanId,
          linkedSampleCode: _linkedSampleCode,
        );
      } else {
        // [CRUD - CREATE]
        await ResearchService.create(
          title: _titleCtrl.text,
          category: _category,
          summary: _summaryCtrl.text,
          methodology: _methodologyCtrl.text,
          observation: _observationCtrl.text,
          linkedScanId: _linkedScanId,
          linkedSampleCode: _linkedSampleCode,
        );
      }
      if (!mounted) return;
      showAppSnackBar(
        context,
        _isEdit
            ? 'Dokumentasi penelitian berhasil diperbarui.'
            : 'Dokumentasi penelitian berhasil disimpan.',
        isSuccess: true,
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal menyimpan: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (!_isEdit) return;
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Hapus Dokumentasi?',
      message: 'Catatan penelitian ini akan dihapus permanen.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok) return;
    await ResearchService.delete(widget.existing!.id);
    if (!mounted) return;
    showAppSnackBar(context, 'Dokumentasi dihapus.', isSuccess: true);
    Navigator.of(context).pop();
  }

  Future<void> _exportSingle() async {
    if (!_isEdit) return;
    final json = const JsonEncoder.withIndent(
      '  ',
    ).convert(widget.existing!.toExportMap());
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) {
      showAppSnackBar(
        context,
        'Dokumentasi disalin dalam format JSON.',
        isSuccess: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEdit ? 'Detail & Ubah Catatan' : 'Catatan Riset Baru'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_isEdit) ...[
            IconButton(
              tooltip: 'Ekspor JSON',
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              onPressed: _exportSingle,
            ),
            IconButton(
              tooltip: 'Hapus catatan',
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 21,
                color: AppColors.danger,
              ),
              onPressed: _delete,
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.sm,
            AppSpacing.pageHorizontal,
            AppSpacing.xxxl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppInputField(
                        label: 'Judul Dokumentasi',
                        hint: 'Contoh: Evaluasi Klaster CIE Lab Fase Ring',
                        controller: _titleCtrl,
                        validator: (v) => (v ?? '').trim().length < 4
                            ? 'Judul minimal 4 karakter.'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.formFieldGap),

                      Text(
                        'Kategori',
                        style: AppTextStyles.label.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: _categories.map((cat) {
                          final sel = _category == cat;
                          return ChoiceChip(
                            label: Text(cat),
                            selected: sel,
                            selectedColor: AppColors.primaryBlue,
                            backgroundColor: AppColors.blueTint,
                            side: BorderSide.none,
                            labelStyle: AppTextStyles.caption.copyWith(
                              color: sel
                                  ? AppColors.surface
                                  : AppColors.deepNavy,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) => setState(() => _category = cat),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.formFieldGap),

                      // Tautkan dengan hasil analisis dari History
                      Text(
                        'Tautkan ke Hasil Analisis (Opsional)',
                        style: AppTextStyles.label.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<String?>(
                        initialValue: _availableScans.any(
                          (s) => s.id == _linkedScanId,
                        )
                            ? _linkedScanId
                            : null,
                        decoration: const InputDecoration(
                          hintText: 'Pilih sampel dari riwayat...',
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Tidak ditautkan'),
                          ),
                          ..._availableScans.map(
                            (s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text(
                                '${s.sampleCode ?? 'Sampel'} (${s.prediction} • ${s.method.toUpperCase()})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          final found = _availableScans
                              .where((s) => s.id == val)
                              .firstOrNull;
                          setState(() {
                            _linkedScanId = val;
                            _linkedSampleCode = found?.sampleCode;
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.formFieldGap),

                      AppInputField(
                        label: 'Ringkasan',
                        hint: 'Ringkasan singkat tujuan atau temuan penelitian',
                        controller: _summaryCtrl,
                        maxLines: 2,
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Ringkasan wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.formFieldGap),

                      AppInputField(
                        label: 'Metodologi / Parameter Model',
                        hint: 'Metode segmentasi, klasifier, pencahayaan slide...',
                        controller: _methodologyCtrl,
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.formFieldGap),

                      AppInputField(
                        label: 'Catatan Pengamatan Mikroskopis',
                        hint: 'Tulis hasil pengamatan morfologi sel atau evaluasi error...',
                        controller: _observationCtrl,
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppPrimaryButton(
                  label: _isEdit ? 'Simpan Perubahan' : 'Simpan Dokumentasi',
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
