import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/scan/screens/custom_camera_screen.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_hive_service.dart';

class _FakeCameraAdapter implements CameraSessionAdapter {
  _FakeCameraAdapter({this.throwOnInit = false});

  final bool throwOnInit;
  bool initialized = false;
  int initCalls = 0;
  int disposeCalls = 0;
  int takePictureCalls = 0;

  @override
  bool get isInitialized => initialized;

  @override
  Future<void> initialize() async {
    initCalls++;
    if (throwOnInit) {
      throw CameraException('INIT_FAILED', 'Kamera gagal init');
    }
    initialized = true;
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {}

  @override
  Future<String> takePicture() async {
    takePictureCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return 'captured_struk.jpg';
  }

  @override
  Widget buildPreview() => const ColoredBox(color: Colors.black);

  @override
  Future<void> dispose() async {
    disposeCalls++;
    initialized = false;
  }
}

Widget _wrapCamera(Widget child) {
  final settings = SettingsProvider(
    hiveService: FakeHiveService(),
    notificationPermissionCheck: () async => true,
  );
  return ChangeNotifierProvider<SettingsProvider>.value(
    value: settings,
    child: MaterialApp(theme: AppTheme.lightTheme, home: child),
  );
}

void main() {
  group('CustomCameraScreen', () {
    testWidgets('izin ditolak permanen menampilkan CameraFallbackView & Catat manual saja', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapCamera(
          CustomCameraScreen(
            requestCameraPermission: () async => PermissionStatus.permanentlyDenied,
            addExpenseBuilder: (_) => const Scaffold(body: Text('Manual Entry')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kamera belum bisa diakses'), findsOneWidget);
      expect(find.byKey(const Key('camera_fallback_gallery_btn')), findsOneWidget);
      expect(find.byKey(const Key('camera_fallback_settings_btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('camera_fallback_manual_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Manual Entry'), findsOneWidget);
    });

    testWidgets('CameraException saat init menampilkan CameraFallbackView', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapCamera(
          CustomCameraScreen(
            requestCameraPermission: () async => PermissionStatus.granted,
            adapterFactory: () => _FakeCameraAdapter(throwOnInit: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kamera belum bisa diakses'), findsOneWidget);
    });

    testWidgets('pilih dari Galeri melepas kamera dan pushReplacement ke Preview', (
      tester,
    ) async {
      final adapter = _FakeCameraAdapter();
      bool? capturedFromCamera;
      String? capturedPath;

      await tester.pumpWidget(
        _wrapCamera(
          CustomCameraScreen(
            requestCameraPermission: () async => PermissionStatus.granted,
            adapterFactory: () => adapter,
            pickGalleryImage: () async => 'gallery_struk.jpg',
            previewCropBuilder: (path, fromCamera) {
              capturedPath = path;
              capturedFromCamera = fromCamera;
              return const Scaffold(body: Text('Preview Crop'));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('camera_gallery_btn')));
      await tester.pumpAndSettle();

      expect(capturedPath, 'gallery_struk.jpg');
      expect(capturedFromCamera, isFalse);
      expect(adapter.disposeCalls, greaterThanOrEqualTo(1));
      expect(find.text('Preview Crop'), findsOneWidget);
    });

    testWidgets('lifecycle paused melepas kamera, resumed re-init, dan shutter single-flight', (
      tester,
    ) async {
      final adapters = <_FakeCameraAdapter>[];
      await tester.pumpWidget(
        _wrapCamera(
          CustomCameraScreen(
            requestCameraPermission: () async => PermissionStatus.granted,
            adapterFactory: () {
              final a = _FakeCameraAdapter();
              adapters.add(a);
              return a;
            },
            previewCropBuilder:
                (_, __) => const Scaffold(body: Text('Preview Crop')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(adapters, hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(adapters.first.disposeCalls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(adapters, hasLength(2));

      await tester.tap(find.byKey(const Key('camera_shutter_btn')));
      await tester.tap(find.byKey(const Key('camera_shutter_btn')));
      await tester.pumpAndSettle();

      expect(adapters.last.takePictureCalls, 1);
      expect(find.text('Preview Crop'), findsOneWidget);
    });
  });
}
