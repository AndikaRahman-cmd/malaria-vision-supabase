import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/tema/tema.dart';
import '../models/catatan.dart';
import '../models/riwayat_scan.dart';
import '../services/catatan_service.dart';
import '../widgets/komponen.dart';
import 'form_catatan.dart';

class ResearchNotesScreen extends StatefulWidget {
  const ResearchNotesScreen({super.key});

  @override
  State<ResearchNotesScreen> createState() => _ResearchNotesScreenState();
}

class _ResearchNotesScreenState extends State<ResearchNotesScreen> {
  final _searchCtrl = TextEditingController();
  List<ResearchNote> _notes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    ResearchService.revision.addListener(_load);
  }

  @override
  void dispose() {
    ResearchService.revision.removeListener(_load);
    _searchCtrl.dispose();
    super.dispose();
  }

  // [CRUD - READ] Muat semua catatan riset dari Supabase via ResearchService.fetchAll()
  Future<void> _load() async {
    try {
      final list = await ResearchService.fetchAll();
      if (!mounted) return;
      setState(() {
        _notes = list;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<ResearchNote> get _visible {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _notes;
    return _notes.where((n) {
      return n.title.toLowerCase().contains(q) ||
          n.category.toLowerCase().contains(q) ||
          n.summary.toLowerCase().contains(q) ||
          (n.linkedSampleCode ?? '').toLowerCase().contains(q);
    }).toList();
  }

  // [CRUD - DELETE] Hapus catatan riset via ResearchService.delete()
  Future<void> _deleteNote(ResearchNote note) async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Hapus Dokumentasi?',
      message: 'Catatan penelitian "${note.title}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok) return;
    await ResearchService.delete(note.id);
    if (mounted) {
      showAppSnackBar(
        context,
        'Dokumentasi penelitian berhasil dihapus.',
        isSuccess: true,
      );
    }
  }

  Future<void> _exportAll() async {
    final json = const JsonEncoder.withIndent(
      '  ',
    ).convert(_notes.map((n) => n.toExportMap()).toList());
    await Clipboard.setData(ClipboardData(text: json));
    if (mounted) {
      showAppSnackBar(
        context,
        '${_notes.length} catatan penelitian disalin dalam format JSON.',
        isSuccess: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dokumentasi Penelitian'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_notes.isNotEmpty)
            IconButton(
              tooltip: 'Ekspor semua catatan',
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              onPressed: _exportAll,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ResearchNoteFormScreen(),
          ),
        ),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Catatan Baru'),
      ),
      body: SafeArea(
        child: _loading
            ? const AppLoadingState(title: 'Memuat dokumentasi penelitian...')
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  88,
                ),
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari judul, kategori, atau kode sampel...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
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
                  const SizedBox(height: AppSpacing.lg),
                  if (list.isEmpty)
                    AppEmptyState(
                      icon: Icons.menu_book_outlined,
                      title: 'Belum Ada Dokumentasi',
                      subtitle:
                          'Catat evaluasi model, pengamatan mikroskopis, dan tautkan langsung ke hasil analisis.',
                      actionLabel: 'Buat Catatan Pertama',
                      onAction: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ResearchNoteFormScreen(),
                        ),
                      ),
                    )
                  else
                    ...list.map(
                      (note) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: AppCard(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ResearchNoteFormScreen(existing: note),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  AppStatusBadge.info(note.category),
                                  const SizedBox(width: AppSpacing.sm),
                                  if (note.linkedSampleCode != null)
                                    AppStatusBadge(
                                      label: note.linkedSampleCode!,
                                      color: AppColors.deepNavy,
                                      backgroundColor: AppColors.background,
                                      icon: Icons.link_rounded,
                                    ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Hapus catatan',
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(4),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 19,
                                      color: AppColors.danger,
                                    ),
                                    onPressed: () => _deleteNote(note),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                note.title,
                                style: AppTextStyles.bodySemiBold.copyWith(
                                  color: AppColors.deepNavy,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                note.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.schedule_outlined,
                                    size: 14,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Diperbarui ${formatDateTime(note.updatedAt)}',
                                    style: AppTextStyles.small,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
