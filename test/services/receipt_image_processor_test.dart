import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:money_tracker/services/receipt_image_processor.dart';

void main() {
  group('ReceiptImageProcessor', () {
    test('clampNormalizedRect menormalkan rect terbalik, out-of-bounds, dan < 15%', () {
      final clamped = ReceiptImageProcessor.clampNormalizedRect(
        const Rect.fromLTRB(1.4, 0.92, -0.2, 0.90),
      );

      expect(clamped.left, inInclusiveRange(0.0, 0.85));
      expect(clamped.top, inInclusiveRange(0.0, 0.85));
      expect(clamped.right, inInclusiveRange(0.15, 1.0));
      expect(clamped.bottom, inInclusiveRange(0.15, 1.0));
      expect(clamped.width, greaterThanOrEqualTo(0.15 - 1e-6));
      expect(clamped.height, greaterThanOrEqualTo(0.15 - 1e-6));
    });

    test('crop dan rotasi 90 derajat menghasilkan JPEG valid dengan dimensi terputar', () async {
      final dir = await Directory.systemTemp.createTemp('receipt_proc_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final sourceFile = File('${dir.path}${Platform.pathSeparator}raw.jpg');
      final rawImg = img.Image(width: 200, height: 100);
      img.fill(rawImg, color: img.ColorRgb8(245, 245, 245));
      await sourceFile.writeAsBytes(img.encodeJpg(rawImg, quality: 90));

      final result = await ReceiptImageProcessor.process(
        ReceiptCropRequest(
          sourcePath: sourceFile.path,
          normalizedRect: const Rect.fromLTRB(0.1, 0.1, 0.9, 0.9),
          quarterTurns: 1,
          sourceIsTemporary: true,
        ),
        tempDirectoryProvider: () async => dir,
      );

      expect(result.isTemporaryFile, isTrue);
      expect(result.usedFallbackOriginal, isFalse);
      expect(result.outputPath, isNot(sourceFile.path));

      final outFile = File(result.outputPath);
      expect(await outFile.exists(), isTrue);
      final decoded = img.decodeImage(await outFile.readAsBytes());
      expect(decoded, isNotNull);
      // 200x100 diputar 90° -> 100x200, lalu crop 80% -> ~80x160.
      expect(decoded!.width, closeTo(80, 2));
      expect(decoded.height, closeTo(160, 2));
    });

    test('gambar 0 byte / korup fallback aman ke file asli tanpa crash', () async {
      final dir = await Directory.systemTemp.createTemp('receipt_corrupt_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final emptyFile = File('${dir.path}${Platform.pathSeparator}empty.jpg');
      await emptyFile.writeAsBytes(const <int>[]);

      final result = await ReceiptImageProcessor.process(
        ReceiptCropRequest(
          sourcePath: emptyFile.path,
          normalizedRect: const Rect.fromLTRB(0.1, 0.1, 0.9, 0.9),
          quarterTurns: 1,
          sourceIsTemporary: false,
        ),
        tempDirectoryProvider: () async => dir,
      );

      expect(result.outputPath, emptyFile.path);
      expect(result.isTemporaryFile, isFalse);
      expect(result.usedFallbackOriginal, isTrue);
    });

    test('safeDeleteIfTemporary melindungi file galeri (isTemporary=false)', () async {
      final dir = await Directory.systemTemp.createTemp('receipt_del_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final galleryFile = File('${dir.path}${Platform.pathSeparator}gallery.jpg');
      await galleryFile.writeAsBytes(const <int>[1, 2, 3]);
      final tempFile = File('${dir.path}${Platform.pathSeparator}temp.jpg');
      await tempFile.writeAsBytes(const <int>[1, 2, 3]);

      await ReceiptImageProcessor.safeDeleteIfTemporary(
        galleryFile.path,
        isTemporary: false,
      );
      await ReceiptImageProcessor.safeDeleteIfTemporary(
        tempFile.path,
        isTemporary: true,
      );

      expect(await galleryFile.exists(), isTrue);
      expect(await tempFile.exists(), isFalse);
    });
  });
}
