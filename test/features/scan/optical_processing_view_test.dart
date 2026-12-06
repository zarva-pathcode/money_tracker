import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/scan/widgets/scan_processing_view.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/themes/app_theme.dart';

void main() {
  group('ScanProcessingView (Optical Processing UI)', () {
    testWidgets('menampilkan tahap pipeline, telemetri, dan tombol Batalkan Scan tanpa overflow di 320px', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var cancelled = 0;
      const preview = ReceiptOcrPreview(
        imageWidth: 1000,
        imageHeight: 1500,
        rawText: 'KOPI KENANGAN\nTOTAL Rp 48.500',
        boxes: [
          OcrDetectedBox(normalizedRect: Rect.fromLTRB(0.1, 0.1, 0.6, 0.15)),
          OcrDetectedBox(
            normalizedRect: Rect.fromLTRB(0.1, 0.7, 0.9, 0.78),
            isMonetaryCandidate: true,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ScanProcessingView(
                  preview: preview,
                  progress: const OcrProcessingUpdate(
                    stage: OcrProcessingStage.analyzingCloud,
                  ),
                  compressedBytes: 380 * 1024,
                  elapsed: const Duration(milliseconds: 1200),
                  onCancel: () => cancelled++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('ocr_stage_card')), findsOneWidget);
      expect(find.text('Menganalisis item & total...'), findsOneWidget);
      expect(find.text('1,2 dtk'), findsOneWidget);
      expect(find.text('✓ 380 KB'), findsOneWidget);
      expect(find.text('✓ 2 blok teks'), findsOneWidget);
      expect(find.text('Cloud AI'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('ocr_cancel_button')));
      await tester.pump();
      expect(cancelled, 1);
    });
  });
}
