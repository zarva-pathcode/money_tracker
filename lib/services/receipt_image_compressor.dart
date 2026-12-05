import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Batas aman payload base64 di bawah body worker 2 MiB.
const int kReceiptImageBudgetBytes = 1300 * 1024;

/// Gambar struk yang sudah dikompres dan siap dikirim.
class CompressedReceiptImage {
  const CompressedReceiptImage({
    required this.bytes,
    required this.base64,
    this.mimeType = 'image/jpeg',
  });

  final Uint8List bytes;
  final String base64;
  final String mimeType;

  int get sizeInBytes => bytes.length;
}

class ReceiptImageCompressionException implements Exception {
  const ReceiptImageCompressionException(this.message);

  final String message;

  @override
  String toString() => 'ReceiptImageCompressionException: $message';
}

/// Resize sisi terpanjang ke 1600px/quality 80; jika hasilnya masih di atas
/// budget, kompres ulang ke 1200px/quality 65. Semua pekerjaan CPU berjalan
/// di isolate melalui [compute].
Future<CompressedReceiptImage> compressReceiptImage(
  Uint8List source, {
  int budgetBytes = kReceiptImageBudgetBytes,
}) async {
  if (source.isEmpty) {
    throw const ReceiptImageCompressionException('Gambar struk kosong.');
  }

  try {
    final compressed = await compute(_compressReceiptImage, <String, Object>{
      'bytes': source,
      'budget': budgetBytes,
    });
    if (compressed.isEmpty) {
      throw const ReceiptImageCompressionException(
        'Gambar struk tidak bisa dikompres.',
      );
    }
    return CompressedReceiptImage(
      bytes: compressed,
      base64: base64Encode(compressed),
    );
  } on ReceiptImageCompressionException {
    rethrow;
  } catch (error) {
    throw ReceiptImageCompressionException('Gambar struk tidak bisa dibaca.');
  }
}

Uint8List _compressReceiptImage(Map<String, Object> job) {
  final source = job['bytes'] as Uint8List;
  final budget = job['budget'] as int;

  final decoded = img.decodeImage(source);
  if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
    throw const ReceiptImageCompressionException('Format gambar tidak valid.');
  }

  final oriented = img.bakeOrientation(decoded);
  var encoded = _encodeJpeg(oriented, 1600, 80);
  if (encoded.length > budget) {
    encoded = _encodeJpeg(oriented, 1200, 65);
  }
  return encoded;
}

Uint8List _encodeJpeg(img.Image source, int maxSide, int quality) {
  final longest = source.width > source.height ? source.width : source.height;
  final resized =
      longest > maxSide
          ? img.copyResize(
            source,
            width: source.width >= source.height ? maxSide : null,
            height: source.height > source.width ? maxSide : null,
            interpolation: img.Interpolation.average,
          )
          : source;
  return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
}
