import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:money_tracker/features/scan/screens/custom_camera_screen.dart';
import 'package:money_tracker/features/scan/screens/receipt_preview_crop_screen.dart';
import 'package:money_tracker/features/scan/screens/scan_receipt_screen.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/receipt_image_processor.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_hive_service.dart';

class _NavCameraAdapter implements CameraSessionAdapter {
  _NavCameraAdapter(this.capturePath);
  final String capturePath;
  bool _init = false;

  @override
  bool get isInitialized => _init;

  @override
  Future<void> initialize() async => _init = true;

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {}

  @override
  Future<String> takePicture() async => capturePath;

  @override
  Widget buildPreview() => const ColoredBox(color: Colors.black);

  @override
  Future<void> dispose() async => _init = false;
}

class _FakeOcrService implements ReceiptOcrService {
  _FakeOcrService({this.pendingCompleter, this.error});

  final Completer<ReceiptOcrResult>? pendingCompleter;
  final Object? error;
  int cancelCount = 0;

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) async {
    if (error != null) throw error!;
    if (pendingCompleter != null) return pendingCompleter!.future;
    return const ReceiptOcrResult(
      source: ReceiptOcrSource.gateway,
      merchant: 'Kopi Kenangan',
      total: 48500,
    );
  }

  @override
  void cancel() => cancelCount++;
}

Widget _buildRootApp({
  required SettingsProvider settings,
  required ReceiptOcrService ocrService,
  required Widget Function(BuildContext) cameraBuilder,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      Provider<ReceiptOcrService>.value(value: ocrService),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Builder(
        builder:
            (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('root_scan_btn'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: cameraBuilder),
                    );
                  },
                  child: const Text('Root MainScreen'),
                ),
              ),
            ),
      ),
    ),
  );
}

void main() {
  group('Kontrak Navigator Stack Alur Scan (Anti Black Screen)', () {
    testWidgets(
      'MainScreen tetap di root stack setelah alur penuh Camera -> Preview -> Scan -> AddExpense -> Simpan/Pop',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('nav_full_');
        addTearDown(() {
          if (dir.existsSync()) dir.deleteSync(recursive: true);
        });
        final validJpg = img.encodeJpg(img.Image(width: 4, height: 4));
        final rawFile = File('${dir.path}${Platform.pathSeparator}raw.jpg');
        rawFile.writeAsBytesSync(validJpg);
        final cropFile = File('${dir.path}${Platform.pathSeparator}crop.jpg');
        cropFile.writeAsBytesSync(validJpg);

        final settings = SettingsProvider(
          hiveService: FakeHiveService(),
          notificationPermissionCheck: () async => true,
        );
        final ocr = _FakeOcrService();

        await tester.pumpWidget(
          _buildRootApp(
            settings: settings,
            ocrService: ocr,
            cameraBuilder:
                (_) => CustomCameraScreen(
                  requestCameraPermission: () async => PermissionStatus.granted,
                  adapterFactory: () => _NavCameraAdapter(rawFile.path),
                  previewCropBuilder:
                      (path, fromCam) => ReceiptPreviewCropScreen(
                        imagePath: path,
                        fromCamera: fromCam,
                        previewImageBuilder:
                            (_) => const ColoredBox(color: Colors.white),
                        imageProcessor:
                            (_) async => ReceiptCropResult(
                              outputPath: cropFile.path,
                              isTemporaryFile: true,
                            ),
                        scanScreenBuilder:
                            (croppedPath, isTemp) => ScanReceiptScreen(
                              initialImagePath: croppedPath,
                              isTemporaryImage: isTemp,
                              previewExtractor: (_) async => null,
                              addExpenseScreenBuilder:
                                  (amount, result) => Scaffold(
                                    body: ElevatedButton(
                                      key: const Key('mock_save_btn'),
                                      onPressed: () {},
                                      child: Builder(
                                        builder:
                                            (ctx) => GestureDetector(
                                              onTap: () => Navigator.pop(ctx),
                                              child: Text('Simpan $amount'),
                                            ),
                                      ),
                                    ),
                                  ),
                            ),
                      ),
                ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. MainScreen -> push -> CustomCameraScreen
        await tester.tap(find.byKey(const Key('root_scan_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_shutter_btn')), findsOneWidget);

        // 2. CustomCameraScreen -> pushReplacement -> ReceiptPreviewCropScreen
        await tester.tap(find.byKey(const Key('camera_shutter_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('preview_process_btn')), findsOneWidget);

        // 3. ReceiptPreviewCropScreen -> pushReplacement -> ScanReceiptScreen
        await tester.tap(find.byKey(const Key('preview_process_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
        expect(find.text('Gunakan & Lanjut'), findsOneWidget);

        // 4. ScanReceiptScreen -> pushReplacement -> AddExpenseScreen
        await tester.tap(find.text('Gunakan & Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Simpan 48500.0'), findsOneWidget);

        // 5. AddExpenseScreen -> pop -> kembali tepat ke MainScreen (bukan black screen)
        await tester.tap(find.text('Simpan 48500.0'));
        await tester.pumpAndSettle();
        expect(find.text('Root MainScreen'), findsOneWidget);
      },
    );

    testWidgets('Batalkan Scan di ScanReceiptScreen membatalkan OCR dan kembali ke MainScreen', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('nav_cancel_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final validJpg = img.encodeJpg(img.Image(width: 4, height: 4));
      final cropFile = File('${dir.path}${Platform.pathSeparator}crop.jpg');
      cropFile.writeAsBytesSync(validJpg);

      final settings = SettingsProvider(
        hiveService: FakeHiveService(),
        notificationPermissionCheck: () async => true,
      );
      final pending = Completer<ReceiptOcrResult>();
      final ocr = _FakeOcrService(pendingCompleter: pending);

      await tester.pumpWidget(
        _buildRootApp(
          settings: settings,
          ocrService: ocr,
          cameraBuilder:
              (_) => ScanReceiptScreen(
                initialImagePath: cropFile.path,
                isTemporaryImage: true,
                previewExtractor: (_) async => null,
              ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('root_scan_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const Key('ocr_cancel_button')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('ocr_cancel_button')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('ocr_cancel_button')));
      await tester.pumpAndSettle();

      expect(ocr.cancelCount, greaterThanOrEqualTo(1));
      expect(find.text('Root MainScreen'), findsOneWidget);
      expect(cropFile.existsSync(), isFalse);
    });

    testWidgets(
      'NOT_A_RECEIPT menampilkan pesan bukan struk tanpa fallback lokal',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('nav_not_receipt_');
        addTearDown(() {
          if (dir.existsSync()) dir.deleteSync(recursive: true);
        });
        final validJpg = img.encodeJpg(img.Image(width: 4, height: 4));
        final cropFile = File('${dir.path}${Platform.pathSeparator}crop.jpg');
        cropFile.writeAsBytesSync(validJpg);

        final settings = SettingsProvider(
          hiveService: FakeHiveService(),
          notificationPermissionCheck: () async => true,
        );
        final ocr = _FakeOcrService(
          error: const ReceiptOcrException(
            code: 'NOT_A_RECEIPT',
            message:
                'Gambar ini tidak terlihat seperti struk belanja atau '
                'bukti pembayaran. Coba foto ulang struk dengan pencahayaan '
                'yang jelas.',
            fallbackReason: '',
          ),
        );

        await tester.pumpWidget(
          _buildRootApp(
            settings: settings,
            ocrService: ocr,
            cameraBuilder:
                (_) => ScanReceiptScreen(
                  initialImagePath: cropFile.path,
                  isTemporaryImage: true,
                  previewExtractor: (_) async => null,
                ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('root_scan_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Gambar ini tidak terlihat seperti struk belanja atau bukti '
            'pembayaran. Coba foto ulang struk dengan pencahayaan yang jelas.',
          ),
          findsOneWidget,
        );
        expect(find.text('Gunakan & Lanjut'), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Root MainScreen'), findsOneWidget);
      },
    );

    testWidgets(
      'Foto Ulang dan Catat manual saja menjaga MainScreen tetap hidup di stack bawah',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('nav_retake_');
        addTearDown(() {
          if (dir.existsSync()) dir.deleteSync(recursive: true);
        });
        final rawFile = File('${dir.path}${Platform.pathSeparator}raw.jpg');
        rawFile.writeAsBytesSync(const <int>[1, 2, 3]);

        final settings = SettingsProvider(
          hiveService: FakeHiveService(),
          notificationPermissionCheck: () async => true,
        );
        final ocr = _FakeOcrService();
        var cameraOpenCount = 0;

        Widget buildCamera(BuildContext _) {
          cameraOpenCount++;
          final denyOnRetake = cameraOpenCount >= 2;
          return CustomCameraScreen(
            requestCameraPermission:
                () async =>
                    denyOnRetake
                        ? PermissionStatus.denied
                        : PermissionStatus.granted,
            adapterFactory: () => _NavCameraAdapter(rawFile.path),
            previewCropBuilder:
                (path, fromCam) => ReceiptPreviewCropScreen(
                  imagePath: path,
                  fromCamera: fromCam,
                  previewImageBuilder:
                      (_) => const ColoredBox(color: Colors.white),
                  cameraScreenBuilder: buildCamera,
                ),
            addExpenseBuilder:
                (_) => Scaffold(
                  body: Center(
                    child: Builder(
                      builder:
                          (ctx) => ElevatedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Manual Simpan'),
                          ),
                    ),
                  ),
                ),
          );
        }

        await tester.pumpWidget(
          _buildRootApp(
            settings: settings,
            ocrService: ocr,
            cameraBuilder: buildCamera,
          ),
        );
        await tester.pumpAndSettle();

        // MainScreen -> CustomCameraScreen -> Shutter -> Preview
        await tester.tap(find.byKey(const Key('root_scan_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('camera_shutter_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('preview_retake_btn')), findsOneWidget);

        // Preview -> Foto Ulang -> CustomCameraScreen (izin ditolak) -> Catat manual saja -> AddExpenseScreen
        await tester.tap(find.byKey(const Key('preview_retake_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('camera_fallback_manual_btn')), findsOneWidget);

        await tester.tap(find.byKey(const Key('camera_fallback_manual_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Manual Simpan'), findsOneWidget);

        // Simpan / Pop -> kembali ke Root MainScreen
        await tester.tap(find.text('Manual Simpan'));
        await tester.pumpAndSettle();
        expect(find.text('Root MainScreen'), findsOneWidget);
      },
    );
  });
}
