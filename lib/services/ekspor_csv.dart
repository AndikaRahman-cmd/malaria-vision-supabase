import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/tema/tema.dart';
import '../models/riwayat_scan.dart';
import '../widgets/komponen.dart';

/// Layanan ekspor laporan analisis dalam format CSV (.csv) menggunakan dialog simpan sistem.
class ReportExportService {
  ReportExportService._();

  /// Bersihkan nama file agar aman di Android SAF, Windows, dan Web.
  static String sanitizeFileName(String raw, {String fallback = 'laporan'}) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  /// Format stempel waktu ringkas `YYYYMMDD_HHMM` untuk nama berkas.
  static String fileTimestamp(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}${two(dt.month)}${two(dt.day)}_${two(dt.hour)}${two(dt.minute)}';
  }

  /// Simpan konten CSV (dengan UTF-8 BOM agar terbaca rapi di Excel) ke berkas nyata.
  /// Mengembalikan `Uri` jika tersimpan, atau `null` jika pengguna membatalkan.
  static Future<Uri?> saveCsvFile({
    required String fileName,
    required String csvContent,
    String? dialogTitle,
  }) async {
    final encoded = utf8.encode('\uFEFF$csvContent');
    return FilePicker.saveFile(
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
      mimeType: 'text/csv',
      dialogTitle: dialogTitle ?? 'Simpan Laporan CSV',
    );
  }

  /// Tampilkan Bottom Sheet pratinjau + tombol simpan file CSV (.csv)
  /// untuk satu hasil analisis maupun kumpulan rekaman riwayat.
  static Future<void> showCsvExportSheet(
    BuildContext context, {
    required List<ScanRecord> records,
    required String baseFileName,
    required bool anonymized,
  }) async {
    final csv = buildScansCsv(records, anonymize: anonymized);
    final safeBase = sanitizeFileName(baseFileName, fallback: 'CytoMal_Laporan');
    final fileName = '$safeBase.csv';
    final previewLines = csv.split('\n').take(5).join('\n');
    final isBatch = records.length > 1;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.modal)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.md,
              AppSpacing.pageHorizontal,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: AppRadius.circularRadius,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isBatch
                            ? 'Ekspor Riwayat CSV (${records.length} Rekaman)'
                            : 'Ekspor Laporan CSV',
                        style: AppTextStyles.h4.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                    ),
                    if (anonymized) AppStatusBadge.info('Teranonimisasi'),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'File CSV berisi hasil prediksi, label aktual (Ground Truth), skor margin SVM, dan seluruh fitur untuk Excel, SPSS, atau Python.',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  constraints: const BoxConstraints(maxHeight: 130),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.inputRadius,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: Text(
                        previewLines,
                        style: AppTextStyles.small.copyWith(
                          fontFamily: 'monospace',
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Nama file: $fileName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppPrimaryButton(
                  label: 'Simpan File CSV (.csv)',
                  icon: Icons.save_alt_rounded,
                  onPressed: () => _handleSaveCsv(
                    parentContext: context,
                    sheetContext: sheetCtx,
                    fileName: fileName,
                    csvContent: csv,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _handleSaveCsv({
    required BuildContext parentContext,
    required BuildContext sheetContext,
    required String fileName,
    required String csvContent,
  }) async {
    try {
      final savedUri = await saveCsvFile(
        fileName: fileName,
        csvContent: csvContent,
      );
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
      if (!parentContext.mounted) return;
      if (savedUri == null) {
        showAppSnackBar(parentContext, 'Penyimpanan file CSV dibatalkan.');
      } else {
        showAppSnackBar(
          parentContext,
          'File "$fileName" berhasil disimpan.',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
      if (parentContext.mounted) {
        showAppSnackBar(
          parentContext,
          'Gagal menyimpan file CSV: $e',
          isError: true,
        );
      }
    }
  }
}
