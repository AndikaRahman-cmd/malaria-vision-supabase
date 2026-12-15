import 'dart:typed_data';
import 'dart:ui' as ui;

/// Hasil inspeksi kualitas citra nyata sebelum konfirmasi analisis (DESIGN.md 9.6).
class ImageQualityReport {
  final int width;
  final int height;
  final int sizeBytes;
  final String formatLabel;
  final bool isResolutionAdequate;
  final bool isFileSizeAcceptable;
  final List<String> notes;

  const ImageQualityReport({
    required this.width,
    required this.height,
    required this.sizeBytes,
    required this.formatLabel,
    required this.isResolutionAdequate,
    required this.isFileSizeAcceptable,
    required this.notes,
  });

  bool get isReady => isResolutionAdequate && isFileSizeAcceptable;

  String get resolutionText => '$width × $height px';

  String get sizeText {
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }
}

class ImageQualityService {
  ImageQualityService._();

  static Future<ImageQualityReport> inspect(Uint8List bytes) async {
    final format = _detectFormat(bytes);
    int width = 0;
    int height = 0;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      width = frame.image.width;
      height = frame.image.height;
      frame.image.dispose();
      codec.dispose();
    } catch (_) {
      // Biarkan 0 jika tidak dapat didekode.
    }

    final notes = <String>[];
    // Ambang keras 32x32 px agar sel NIH kecil (mis. 50-63 px) tetap dapat dianalisis.
    final resOk = width >= 32 && height >= 32;
    final sizeOk = bytes.length >= 512 && bytes.length <= 15 * 1024 * 1024;

    if (!resOk) {
      notes.add(
        'Resolusi citra terlalu rendah ($width × $height px). Minimal 32 × 32 px agar sel dapat diproses.',
      );
    } else if (width < 64 || height < 64) {
      notes.add(
        'Resolusi sel cukup kecil ($width × $height px), tetap dapat dianalisis oleh pipeline 128 × 128 px.',
      );
    } else if (width < 128 || height < 128) {
      notes.add(
        'Resolusi sel ($width × $height px) sesuai kisaran citra satu sel dataset NIH.',
      );
    } else {
      notes.add('Resolusi citra memadai untuk ekstraksi 46 fitur sel darah merah.');
    }

    if (!sizeOk) {
      notes.add('Ukuran berkas berada di luar batas yang didukung (512 B – 15 MB).');
    } else {
      notes.add('Format berkas $format valid dan siap dikonfirmasi.');
    }

    return ImageQualityReport(
      width: width,
      height: height,
      sizeBytes: bytes.length,
      formatLabel: format,
      isResolutionAdequate: resOk,
      isFileSizeAcceptable: sizeOk,
      notes: notes,
    );
  }

  static String _detectFormat(Uint8List b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return 'JPEG';
    }
    if (b.length >= 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47) {
      return 'PNG';
    }
    if (b.length >= 4 && b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46) {
      return 'WEBP';
    }
    return 'IMAGE';
  }
}
