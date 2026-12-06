import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/local_ocr_service.dart';
import 'package:money_tracker/services/ocr_service.dart';

void main() {
  group('OCR Quick-Pass & Pass-0 Reuse', () {
    test('buildDetectedBoxes menormalkan koordinat dan menandai kandidat total', () {
      final boxes = OcrService.buildDetectedBoxes(
        imageWidth: 1000,
        imageHeight: 2000,
        lines: const [
          (rect: Rect.fromLTRB(100, 100, 600, 160), text: 'KOPI KENANGAN'),
          (rect: Rect.fromLTRB(100, 300, 900, 360), text: 'Kopi Susu 24.000'),
          (rect: Rect.fromLTRB(100, 1400, 900, 1480), text: 'TOTAL Rp 48.500'),
        ],
      );

      expect(boxes, hasLength(3));
      expect(boxes[0].normalizedRect.left, closeTo(0.1, 1e-6));
      expect(boxes[0].normalizedRect.top, closeTo(0.05, 1e-6));
      expect(boxes[0].isMonetaryCandidate, isFalse);
      expect(boxes[2].isMonetaryCandidate, isTrue);
    });

    test('buildDetectedBoxes aman saat dimensi <= 0', () {
      final boxes = OcrService.buildDetectedBoxes(
        imageWidth: 0,
        imageHeight: -10,
        lines: const [
          (rect: Rect.fromLTRB(10, 10, 50, 30), text: 'TOTAL 10.000'),
        ],
      );
      expect(boxes, isEmpty);
    });

    test('LocalOcrService meneruskan precomputedLocalText agar pass-0 tidak diulang', () async {
      String? receivedPrecomputed;
      final local = LocalOcrService(
        textReader: (path, {String? precomputedPass0Text}) async {
          receivedPrecomputed = precomputedPass0Text;
          return precomputedPass0Text ?? '';
        },
      );

      final result = await local.extractReceipt(
        'struk.jpg',
        precomputedLocalText: Future<String?>.value('WARUNG MAJU\nTOTAL 35.000'),
      );

      expect(receivedPrecomputed, 'WARUNG MAJU\nTOTAL 35.000');
      expect(result.merchant, 'WARUNG MAJU');
      expect(result.total, 35000);
    });
  });
}
