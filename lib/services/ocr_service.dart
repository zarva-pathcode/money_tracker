import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../utils/app_logger.dart';

/// Status hasil pemindaian struk.
enum ScanReceiptStatus {
  success,
  cancelled,
  permissionDenied,
  ocrFailed,
  noTextDetected,
}

/// Hasil pemindaian yang membedakan batal, izin, dan kegagalan nyata.
class ScanReceiptResult {
  final ScanReceiptStatus status;
  final String? imagePath;
  final String? message;

  const ScanReceiptResult._(this.status, {this.imagePath, this.message});

  const ScanReceiptResult.success(String path)
    : this._(ScanReceiptStatus.success, imagePath: path);

  const ScanReceiptResult.cancelled() : this._(ScanReceiptStatus.cancelled);

  const ScanReceiptResult.permissionDenied(String message)
    : this._(ScanReceiptStatus.permissionDenied, message: message);

  const ScanReceiptResult.failure(String message)
    : this._(ScanReceiptStatus.ocrFailed, message: message);

  const ScanReceiptResult.noText(String message)
    : this._(ScanReceiptStatus.noTextDetected, message: message);

  bool get isSuccess => status == ScanReceiptStatus.success;
}

/// Fungsi top-level untuk preprocessing di isolate latar belakang via [compute].
Uint8List? _contrastIsolate(Uint8List bytes) {
  final original = img.decodeImage(bytes);
  if (original == null || original.width <= 0 || original.height <= 0) {
    return null;
  }
  final prepared = OcrService._addWhiteBorder(
    OcrService.ensureMinWidth(original),
  );
  final gray = img.grayscale(prepared);
  final enhanced = img.adjustColor(gray, contrast: 1.8, brightness: 0.05);
  final sharp = img.convolution(
    enhanced,
    filter: [-1, -1, -1, -1, 9, -1, -1, -1, -1],
    div: 1,
    offset: 0,
  );
  return Uint8List.fromList(img.encodeJpg(sharp, quality: 90));
}

Uint8List? _binarizeIsolate(Uint8List bytes) {
  final original = img.decodeImage(bytes);
  if (original == null || original.width <= 0 || original.height <= 0) {
    return null;
  }
  final prepared = OcrService._addWhiteBorder(
    OcrService.ensureMinWidth(original),
  );
  final gray = img.grayscale(prepared);
  final blurred = img.gaussianBlur(gray, radius: 1);
  final bw = OcrService.adaptiveThreshold(blurred);
  final sharp = img.convolution(
    bw,
    filter: [-1, -1, -1, -1, 9, -1, -1, -1, -1],
    div: 1,
    offset: 0,
  );
  return Uint8List.fromList(img.encodeJpg(sharp, quality: 90));
}

Uint8List? _combinedIsolate(Uint8List bytes) {
  final original = img.decodeImage(bytes);
  if (original == null || original.width <= 0 || original.height <= 0) {
    return null;
  }
  final prepared = OcrService._addWhiteBorder(
    OcrService.ensureMinWidth(original),
  );
  final gray = img.grayscale(prepared);
  final blurred = img.gaussianBlur(gray, radius: 1);
  final bw = OcrService.adaptiveThreshold(blurred);
  final enhanced = img.adjustColor(bw, contrast: 1.5, brightness: 0.0);
  final sharp = img.convolution(
    enhanced,
    filter: [-1, -1, -1, -1, 9, -1, -1, -1, -1],
    div: 1,
    offset: 0,
  );
  return Uint8List.fromList(img.encodeJpg(sharp, quality: 90));
}

class OcrService {
  static TextRecognizer? _textRecognizer;

  static TextRecognizer get _recognizer =>
      _textRecognizer ??= TextRecognizer(script: TextRecognitionScript.latin);

  static const _maxRetries = 3;
  static const _minImageWidth = 1000;
  static const _borderWidth = 10;

  /// Membuka kamera (mode filter untuk teks lebih jelas).
  ///
  /// Hasil membedakan user membatalkan, izin ditolak, dan kegagalan scanner.
  static Future<ScanReceiptResult> scanDocument() {
    return scanDocumentWithRunner(() async {
      final scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormats: {DocumentFormat.jpeg},
          mode: ScannerMode.filter,
          pageLimit: 1,
          isGalleryImport: true,
        ),
      );
      String? imagePath;
      try {
        final result = await scanner.scanDocument();
        if (result.images != null && result.images!.isNotEmpty) {
          imagePath = result.images!.first;
        }
      } finally {
        try {
          await scanner.close();
        } catch (error) {
          AppLogger.warn('OCR', 'Gagal menutup scanner', error);
        }
      }
      return imagePath;
    });
  }

  /// Titik uji untuk scanner tanpa memanggil plugin platform.
  static Future<ScanReceiptResult> scanDocumentWithRunner(
    Future<String?> Function() runner,
  ) async {
    try {
      final path = await runner();
      if (path == null || path.trim().isEmpty) {
        return const ScanReceiptResult.cancelled();
      }
      return ScanReceiptResult.success(path);
    } on PlatformException catch (error) {
      AppLogger.warn('OCR', 'scanDocument gagal code=${error.code}');
      if (_isPermissionCode(error.code)) {
        return const ScanReceiptResult.permissionDenied(
          'Izin kamera diperlukan untuk memindai struk. '
          'Aktifkan izin kamera di Pengaturan lalu coba lagi.',
        );
      }
      return ScanReceiptResult.failure(mapError(error));
    } on MissingPluginException {
      return ScanReceiptResult.failure(
        mapError(MissingPluginException('scanner')),
      );
    } catch (error) {
      AppLogger.error('OCR', 'scanDocument gagal', error);
      return ScanReceiptResult.failure(mapError(error));
    }
  }

  /// Pesan aman untuk UI; tidak pernah membocorkan teks exception.
  static String mapError(Object error) {
    if (error is PlatformException) {
      if (_isPermissionCode(error.code)) {
        return 'Izin kamera diperlukan untuk memindai struk. '
            'Aktifkan izin kamera di Pengaturan lalu coba lagi.';
      }
      return 'Gagal memindai struk. Pastikan kamera berfungsi lalu coba lagi.';
    }
    if (error is MissingPluginException) {
      return 'Fitur pemindai struk tidak tersedia di perangkat ini.';
    }
    if (error is FileSystemException) {
      return 'Gagal membaca gambar struk. Coba pilih atau ambil foto ulang.';
    }
    return 'Gagal memindai struk. Coba lagi dengan pencahayaan yang cukup.';
  }

  static bool _isPermissionCode(String code) {
    final normalized = code.toLowerCase();
    return normalized.contains('permission') ||
        normalized.contains('denied') ||
        normalized.contains('camera_access');
  }

  /// Ekstrak teks dengan 4 pass: original → contrast → binarize → combined
  static Future<String> extractText(String imagePath) async {
    Uint8List? cachedBytes;

    for (int attempt = 0; attempt <= _maxRetries; attempt++) {
      String path = imagePath;
      String? tempPath;

      try {
        if (attempt > 0) {
          cachedBytes ??= await File(imagePath).readAsBytes();
          Uint8List? processed;
          String prefix = 'ocr_';
          if (attempt == 1) {
            prefix = 'contrast_';
            processed = await compute(_contrastIsolate, cachedBytes);
          } else if (attempt == 2) {
            prefix = 'bw_';
            processed = await compute(_binarizeIsolate, cachedBytes);
          } else if (attempt == 3) {
            prefix = 'combined_';
            processed = await compute(_combinedIsolate, cachedBytes);
          }
          if (processed != null) {
            tempPath = await _saveTempBytes(processed, prefix);
            path = tempPath;
          }
        }

        final inputImage = InputImage.fromFilePath(path);
        final recognizedText = await _recognizer.processImage(inputImage);
        final text = recognizedText.text.trim();
        AppLogger.debug(
          'OCR',
          'Pass $attempt menerima ${text.length} karakter',
        );

        if (_hasReadableText(text)) {
          AppLogger.debug(
            'OCR',
            'Pass $attempt diterima (${text.length} chars)',
          );
          return text;
        }
        AppLogger.debug(
          'OCR',
          'Pass $attempt ditolak (${text.length} chars, tidak ada digit)',
        );
      } catch (e) {
        AppLogger.error('OCR', 'extractText pass $attempt gagal', e);
      } finally {
        if (tempPath != null) {
          try {
            await File(tempPath).delete();
          } catch (error) {
            AppLogger.debug('OCR', 'Gagal menghapus file sementara', error);
          }
        }
      }
    }

    return "";
  }

  /// Validasi: minimal ada 1 angka yang terbaca (bukan sekadar noise)
  static bool _hasReadableText(String text) {
    if (text.isEmpty) return false;
    return RegExp(r'\d').hasMatch(text);
  }

  /// Upscale otomatis: jika gambar < 1000px, resize proporsional.
  /// Aman untuk gambar korup berdimensi 0×0.
  static img.Image ensureMinWidth(img.Image original) {
    if (original.width <= 0 ||
        original.height <= 0 ||
        original.width >= _minImageWidth) {
      return original;
    }
    final scale = _minImageWidth / original.width;
    return img.resize(
      original,
      width: (original.width * scale).toInt(),
      height: (original.height * scale).toInt(),
      interpolation: img.Interpolation.linear,
    );
  }

  /// Tambahkan white border (10px) di tepi gambar
  /// Mencegah MLKit salah crop edge detection
  static img.Image _addWhiteBorder(img.Image src) {
    final result = img.Image(
      width: src.width + _borderWidth * 2,
      height: src.height + _borderWidth * 2,
    );
    img.fill(result, color: img.ColorRgba8(255, 255, 255, 255));
    img.compositeImage(result, src, dstX: _borderWidth, dstY: _borderWidth);
    return result;
  }

  /// Thresholding adaptif: pixel > mean*1.15 → putih, sisanya hitam.
  /// Aman untuk gambar 0×0 (mencegah IntegerDivisionByZeroException).
  static img.Image adaptiveThreshold(img.Image src) {
    final count = src.width * src.height;
    if (count == 0) return src;

    int total = 0;
    for (final p in src) {
      total += p.r.toInt();
    }
    final mean = total ~/ count;
    final threshold = (mean * 1.15).clamp(90, 200).toInt();

    final result = img.Image(width: src.width, height: src.height);
    for (final p in src) {
      final l = p.r.toInt();
      if (l > threshold) {
        result.setPixelRgba(p.x, p.y, 255, 255, 255, 255);
      } else {
        result.setPixelRgba(p.x, p.y, 0, 0, 0, 255);
      }
    }
    return result;
  }

  static Future<String> _saveTempBytes(Uint8List jpg, String prefix) async {
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}${Platform.pathSeparator}$prefix${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(path).writeAsBytes(jpg);
    return path;
  }

  static void dispose() {
    final recognizer = _textRecognizer;
    _textRecognizer = null;
    if (recognizer == null) return;
    try {
      recognizer.close();
    } catch (error) {
      AppLogger.debug('OCR', 'Gagal menutup TextRecognizer', error);
    }
  }
}
