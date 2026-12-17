import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/receipt_ocr_result.dart';
import '../utils/app_logger.dart';
import 'receipt_ocr_service.dart';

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

  /// Membuka kamera sistem lewat `image_picker`.
  ///
  /// Document Scanner MLKit native di sebagian perangkat menampilkan layar
  /// hitam dan tidak pernah mengembalikan hasil, jadi sumber gambar diganti
  /// ke kamera sistem yang lebih stabil.
  static Future<ScanReceiptResult> scanDocument() {
    AppLogger.debug('OCR', 'ImagePicker kamera dibuka');
    return scanDocumentWithPicker(
      () => ImagePicker().pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
      ),
    );
  }

  /// Titik uji untuk sumber gambar tanpa memanggil plugin platform.
  static Future<ScanReceiptResult> scanDocumentWithPicker(
    Future<XFile?> Function() picker,
  ) {
    return scanDocumentWithRunner(() async {
      final picked = await picker();
      AppLogger.debug('OCR', 'ImagePicker hasil=${picked != null}');
      return picked?.path;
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
    if (error is ReceiptOcrException) {
      if (error.code == ReceiptOcrException.notReceiptCode) {
        return ReceiptOcrException.notReceiptMessage;
      }
      return 'Gagal memindai struk. Coba lagi dengan pencahayaan yang cukup.';
    }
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

  /// Quick-Pass MLKit 1x tanpa preprocessing untuk visualisasi boundingBox
  /// paralel dan reuse pass-0 saat fallback lokal.
  static Future<ReceiptOcrPreview?> extractPreviewWithBoxes(
    String imagePath,
  ) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      if (bytes.isEmpty) return null;
      final decoded = img.decodeImage(bytes);
      if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
        return null;
      }
      final oriented = img.bakeOrientation(decoded);
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await _recognizer.processImage(inputImage);

      final lines = <({Rect rect, String text})>[];
      for (final block in recognized.blocks) {
        for (final line in block.lines) {
          lines.add((rect: line.boundingBox, text: line.text));
        }
      }

      final boxes = buildDetectedBoxes(
        imageWidth: oriented.width,
        imageHeight: oriented.height,
        lines: lines,
      );

      return ReceiptOcrPreview(
        imageWidth: oriented.width,
        imageHeight: oriented.height,
        boxes: boxes,
        rawText: recognized.text.trim(),
      );
    } catch (error) {
      AppLogger.debug('OCR', 'Quick-pass preview gagal', error);
      return null;
    }
  }

  /// Fungsi murni memetakan baris + `boundingBox` ke koordinat normalisasi `[0, 1]`.
  static List<OcrDetectedBox> buildDetectedBoxes({
    required int imageWidth,
    required int imageHeight,
    required List<({Rect rect, String text})> lines,
  }) {
    if (imageWidth <= 0 || imageHeight <= 0) return const <OcrDetectedBox>[];
    final boxes = <OcrDetectedBox>[];
    for (final line in lines) {
      final left = (line.rect.left / imageWidth).clamp(0.0, 1.0);
      final top = (line.rect.top / imageHeight).clamp(0.0, 1.0);
      final right = (line.rect.right / imageWidth).clamp(0.0, 1.0);
      final bottom = (line.rect.bottom / imageHeight).clamp(0.0, 1.0);
      if (right <= left || bottom <= top) continue;
      boxes.add(
        OcrDetectedBox(
          normalizedRect: Rect.fromLTRB(left, top, right, bottom),
          isMonetaryCandidate: isMonetaryCandidateLine(line.text),
        ),
      );
    }
    return boxes;
  }

  static bool isMonetaryCandidateLine(String text) {
    final lower = text.toLowerCase();
    final hasTotalKeyword =
        lower.contains('total') ||
        lower.contains('jumlah') ||
        lower.contains('bayar') ||
        lower.contains('tagihan');
    final hasAmountPattern = RegExp(r'\d{1,3}([.,]\d{3})+').hasMatch(lower);
    return hasTotalKeyword && hasAmountPattern;
  }

  /// Ekstrak teks dengan 4 pass: original → contrast → binarize → combined.
  /// Jika [precomputedPass0Text] sudah mengandung digit valid, pass-0 langsung dipakai ulang.
  static Future<String> extractText(
    String imagePath, {
    String? precomputedPass0Text,
  }) async {
    if (precomputedPass0Text != null &&
        _hasReadableText(precomputedPass0Text.trim())) {
      AppLogger.debug(
        'OCR',
        'Reuse pass-0 Quick-Pass (${precomputedPass0Text.trim().length} chars)',
      );
      return precomputedPass0Text.trim();
    }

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
