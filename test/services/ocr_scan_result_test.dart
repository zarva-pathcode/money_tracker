import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:money_tracker/services/ocr_service.dart';

void main() {
  group('OcrService.scanDocumentWithPicker', () {
    test('picker null berarti user membatalkan', () async {
      final result = await OcrService.scanDocumentWithPicker(() async => null);

      expect(result.status, ScanReceiptStatus.cancelled);
    });

    test('picker sukses mengembalikan path kamera', () async {
      final result = await OcrService.scanDocumentWithPicker(
        () async => XFile('/tmp/struk.jpg'),
      );

      expect(result.status, ScanReceiptStatus.success);
      expect(result.imagePath, '/tmp/struk.jpg');
    });

    test('izin kamera ditolak tetap permissionDenied', () async {
      final result = await OcrService.scanDocumentWithPicker(
        () async => throw PlatformException(code: 'camera_access_denied'),
      );

      expect(result.status, ScanReceiptStatus.permissionDenied);
    });
  });

  group('OcrService.scanDocumentWithRunner', () {
    test(
      'PlatformException dipetakan ke ocrFailed tanpa teks mentah',
      () async {
        final result = await OcrService.scanDocumentWithRunner(
          () async =>
              throw PlatformException(
                code: 'scanner_error',
                message: 'PlatformException internal detail',
              ),
        );

        expect(result.status, ScanReceiptStatus.ocrFailed);
        expect(result.message, isNotEmpty);
        expect(result.message, isNot(contains('PlatformException')));
        expect(result.message, isNot(contains('scanner_error')));
        expect(result.message, isNot(contains('internal detail')));
      },
    );

    test('izin kamera ditolak dipetakan ke permissionDenied', () async {
      final result = await OcrService.scanDocumentWithRunner(
        () async => throw PlatformException(code: 'permission_denied'),
      );

      expect(result.status, ScanReceiptStatus.permissionDenied);
      expect(result.message, isNotNull);
      expect(result.message!.toLowerCase(), contains('izin'));
    });

    test('user membatalkan scanner -> cancelled tanpa error', () async {
      final result = await OcrService.scanDocumentWithRunner(() async => null);

      expect(result.status, ScanReceiptStatus.cancelled);
      expect(result.message, isNull);
    });

    test('scanner sukses mengembalikan path', () async {
      final result = await OcrService.scanDocumentWithRunner(
        () async => '/tmp/struk.jpg',
      );

      expect(result.status, ScanReceiptStatus.success);
      expect(result.imagePath, '/tmp/struk.jpg');
    });

    test('MissingPluginException tidak membocorkan nama exception', () async {
      final result = await OcrService.scanDocumentWithRunner(
        () async => throw MissingPluginException('no scanner'),
      );

      expect(result.status, ScanReceiptStatus.ocrFailed);
      expect(result.message, isNot(contains('MissingPluginException')));
      expect(result.message, isNot(contains('no scanner')));
    });
  });
}
