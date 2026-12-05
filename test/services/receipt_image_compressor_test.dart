import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:money_tracker/services/receipt_image_compressor.dart';

Uint8List _sampleJpeg(int width, int height) {
  final image = img.Image(width: width, height: height);
  final random = Random(7);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgba(
        x,
        y,
        (x * 3 + random.nextInt(24)) % 256,
        (y * 3 + random.nextInt(24)) % 256,
        ((x + y) * 2 + random.nextInt(24)) % 256,
        255,
      );
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 95));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('compressReceiptImage', () {
    test(
      'resize sisi terpanjang ke maksimal 1600px dan mengecilkan byte',
      () async {
        final source = _sampleJpeg(2400, 1600);

        final result = await compressReceiptImage(source);

        final decoded = img.decodeImage(result.bytes)!;
        expect(max(decoded.width, decoded.height), lessThanOrEqualTo(1600));
        expect(result.bytes.length, lessThan(source.length));
        expect(result.mimeType, 'image/jpeg');
        expect(base64Decode(result.base64), result.bytes);
      },
    );

    test(
      'kompres ulang ke 1200px saat hasil pertama melewati budget',
      () async {
        final source = _sampleJpeg(2000, 1400);

        final result = await compressReceiptImage(source, budgetBytes: 1);

        final decoded = img.decodeImage(result.bytes)!;
        expect(max(decoded.width, decoded.height), lessThanOrEqualTo(1200));
      },
    );

    test('gambar rusak menghasilkan exception yang bisa dipetakan', () async {
      await expectLater(
        compressReceiptImage(Uint8List.fromList([1, 2, 3, 4])),
        throwsA(isA<ReceiptImageCompressionException>()),
      );
    });
  });
}
