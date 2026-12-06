import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../utils/app_logger.dart';

/// Permintaan crop & rotasi gambar struk.
class ReceiptCropRequest {
  const ReceiptCropRequest({
    required this.sourcePath,
    required this.normalizedRect,
    this.quarterTurns = 0,
    this.sourceIsTemporary = false,
  });

  final String sourcePath;
  final Rect normalizedRect;
  final int quarterTurns;
  final bool sourceIsTemporary;
}

/// Hasil pemrosesan crop & rotasi struk.
class ReceiptCropResult {
  const ReceiptCropResult({
    required this.outputPath,
    required this.isTemporaryFile,
    this.usedFallbackOriginal = false,
  });

  final String outputPath;
  final bool isTemporaryFile;
  final bool usedFallbackOriginal;
}

/// Pemroses gambar struk di isolate (`compute`) untuk crop dan rotasi 90°.
class ReceiptImageProcessor {
  const ReceiptImageProcessor._();

  static const Rect fullRect = Rect.fromLTRB(0, 0, 1, 1);

  /// Menormalkan `Rect` agar berada di `[0, 1]`, tidak terbalik, dan punya
  /// lebar/tinggi minimal [minExtent].
  static Rect clampNormalizedRect(Rect rect, {double minExtent = 0.15}) {
    final safeMin = minExtent.clamp(0.05, 0.9);
    var left = (rect.left.isFinite ? rect.left : 0.0).clamp(0.0, 1.0);
    var right = (rect.right.isFinite ? rect.right : 1.0).clamp(0.0, 1.0);
    var top = (rect.top.isFinite ? rect.top : 0.0).clamp(0.0, 1.0);
    var bottom = (rect.bottom.isFinite ? rect.bottom : 1.0).clamp(0.0, 1.0);

    if (left > right) {
      final tmp = left;
      left = right;
      right = tmp;
    }
    if (top > bottom) {
      final tmp = top;
      top = bottom;
      bottom = tmp;
    }

    if (right - left < safeMin) {
      if (left + safeMin <= 1.0) {
        right = left + safeMin;
      } else {
        right = 1.0;
        left = (1.0 - safeMin).clamp(0.0, 1.0);
      }
    }
    if (bottom - top < safeMin) {
      if (top + safeMin <= 1.0) {
        bottom = top + safeMin;
      } else {
        bottom = 1.0;
        top = (1.0 - safeMin).clamp(0.0, 1.0);
      }
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  /// Memotong & memutar gambar di background isolate. Jika file kosong/korup,
  /// mengembalikan path asli secara aman (`usedFallbackOriginal: true`).
  static Future<ReceiptCropResult> process(
    ReceiptCropRequest request, {
    Future<Directory> Function()? tempDirectoryProvider,
  }) async {
    final normalizedTurns = request.quarterTurns % 4;
    final clamped = clampNormalizedRect(request.normalizedRect);
    final isNoOp =
        normalizedTurns == 0 &&
        (clamped.left - 0.0).abs() < 0.005 &&
        (clamped.top - 0.0).abs() < 0.005 &&
        (clamped.right - 1.0).abs() < 0.005 &&
        (clamped.bottom - 1.0).abs() < 0.005;

    if (isNoOp) {
      return ReceiptCropResult(
        outputPath: request.sourcePath,
        isTemporaryFile: request.sourceIsTemporary,
      );
    }

    try {
      final file = File(request.sourcePath);
      if (!await file.exists()) {
        return ReceiptCropResult(
          outputPath: request.sourcePath,
          isTemporaryFile: request.sourceIsTemporary,
          usedFallbackOriginal: true,
        );
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return ReceiptCropResult(
          outputPath: request.sourcePath,
          isTemporaryFile: request.sourceIsTemporary,
          usedFallbackOriginal: true,
        );
      }

      final processed = await compute(_cropAndRotateIsolate, <String, Object>{
        'bytes': bytes,
        'left': clamped.left,
        'top': clamped.top,
        'right': clamped.right,
        'bottom': clamped.bottom,
        'turns': normalizedTurns,
      });

      if (processed == null || processed.isEmpty) {
        return ReceiptCropResult(
          outputPath: request.sourcePath,
          isTemporaryFile: request.sourceIsTemporary,
          usedFallbackOriginal: true,
        );
      }

      final dir = await (tempDirectoryProvider ?? getTemporaryDirectory)();
      final outPath =
          '${dir.path}${Platform.pathSeparator}'
          'crop_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(outPath).writeAsBytes(processed);
      return ReceiptCropResult(outputPath: outPath, isTemporaryFile: true);
    } catch (error) {
      AppLogger.warn('OCR', 'Crop struk gagal, pakai gambar asli', error);
      return ReceiptCropResult(
        outputPath: request.sourcePath,
        isTemporaryFile: request.sourceIsTemporary,
        usedFallbackOriginal: true,
      );
    }
  }

  /// Menghapus file hanya bila berasal dari file sementara aplikasi.
  static Future<void> safeDeleteIfTemporary(
    String? path, {
    required bool isTemporary,
  }) async {
    if (!isTemporary || path == null || path.trim().isEmpty) return;
    try {
      final file = File(path);
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (error) {
      AppLogger.debug('OCR', 'Gagal menghapus file crop sementara', error);
    }
  }
}

Uint8List? _cropAndRotateIsolate(Map<String, Object> job) {
  final source = job['bytes'] as Uint8List;
  final left = job['left'] as double;
  final top = job['top'] as double;
  final right = job['right'] as double;
  final bottom = job['bottom'] as double;
  final turns = job['turns'] as int;

  final decoded = img.decodeImage(source);
  if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
    return null;
  }

  var working = img.bakeOrientation(decoded);
  if (turns != 0) {
    working = img.copyRotate(working, angle: turns * 90);
  }

  final w = working.width;
  final h = working.height;
  if (w <= 0 || h <= 0) return null;

  final x = (left * w).round().clamp(0, w - 1);
  final y = (top * h).round().clamp(0, h - 1);
  final cropW = ((right - left) * w).round().clamp(1, w - x);
  final cropH = ((bottom - top) * h).round().clamp(1, h - y);

  final cropped = img.copyCrop(
    working,
    x: x,
    y: y,
    width: cropW,
    height: cropH,
  );
  return Uint8List.fromList(img.encodeJpg(cropped, quality: 92));
}
