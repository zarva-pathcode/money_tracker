import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/scan/screens/receipt_preview_crop_screen.dart';
import 'package:money_tracker/services/receipt_image_processor.dart';
import 'package:money_tracker/themes/app_theme.dart';

void main() {
  group('ReceiptPreviewCropScreen', () {
    testWidgets('Putar 90° & Reset memperbarui state dan Proses Struk meneruskan hasil crop', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('crop_screen_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final rawFile = File('${dir.path}${Platform.pathSeparator}raw.jpg');
      rawFile.writeAsBytesSync(const <int>[1, 2, 3]);

      ReceiptCropRequest? capturedRequest;
      String? scanPath;
      bool? scanIsTemp;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ReceiptPreviewCropScreen(
            imagePath: rawFile.path,
            fromCamera: true,
            previewImageBuilder: (_) => const ColoredBox(color: Colors.white),
            imageProcessor: (req) async {
              capturedRequest = req;
              return ReceiptCropResult(
                outputPath: '${dir.path}${Platform.pathSeparator}cropped.jpg',
                isTemporaryFile: true,
              );
            },
            scanScreenBuilder: (path, isTemp) {
              scanPath = path;
              scanIsTemp = isTemp;
              return const Scaffold(body: Text('Scan Screen'));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preview_rotate_btn')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('preview_reset_btn')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('preview_rotate_btn')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('preview_process_btn')));
      await tester.pumpAndSettle();

      expect(capturedRequest?.quarterTurns, 1);
      expect(scanPath, endsWith('cropped.jpg'));
      expect(scanIsTemp, isTrue);
      expect(find.text('Scan Screen'), findsOneWidget);
    });

    testWidgets('Foto Ulang melindungi file galeri (fromCamera=false)', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('crop_retake_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final galleryFile = File('${dir.path}${Platform.pathSeparator}gal.jpg');
      galleryFile.writeAsBytesSync(const <int>[1, 2, 3]);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ReceiptPreviewCropScreen(
            imagePath: galleryFile.path,
            fromCamera: false,
            previewImageBuilder: (_) => const ColoredBox(color: Colors.white),
            cameraScreenBuilder: (_) => const Scaffold(body: Text('Camera')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preview_retake_btn')));
      await tester.pumpAndSettle();

      expect(galleryFile.existsSync(), isTrue);
      expect(find.text('Camera'), findsOneWidget);
    });
  });
}
