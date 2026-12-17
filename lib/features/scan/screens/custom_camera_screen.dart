import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:money_tracker/features/scan/screens/receipt_preview_crop_screen.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../widgets/camera_fallback_view.dart';

/// Abstraksi sesi kamera agar lifecycle dan capture bisa diuji tanpa hardware.
abstract interface class CameraSessionAdapter {
  bool get isInitialized;
  Future<void> initialize();
  Future<void> setFlashMode(FlashMode mode);
  Future<void> setFocusPoint(Offset normalizedPoint);
  Future<String> takePicture();
  Widget buildPreview();
  Future<void> dispose();
}

class _PluginCameraSessionAdapter implements CameraSessionAdapter {
  CameraController? _controller;
  bool _isDisposed = false;

  @override
  bool get isInitialized =>
      !_isDisposed && (_controller?.value.isInitialized ?? false);

  @override
  Future<void> initialize() async {
    if (_isDisposed) {
      throw CameraException(
        'DISPOSED',
        'Adapter kamera sudah dilepas.',
      );
    }
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException('NO_CAMERA', 'Kamera tidak tersedia di perangkat.');
    }
    final selected = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      selected,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    if (_isDisposed) {
      await controller.dispose();
      throw CameraException(
        'DISPOSED',
        'Adapter kamera sudah dilepas.',
      );
    }
    _controller = controller;
    try {
      await controller.initialize();
      try {
        await controller.setFlashMode(FlashMode.auto);
      } catch (_) {}
    } catch (_) {
      if (identical(_controller, controller)) {
        _controller = null;
      }
      await controller.dispose();
      rethrow;
    }
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {
    final c = _controller;
    if (_isDisposed || c == null || !c.value.isInitialized) return;
    await c.setFlashMode(mode);
  }

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {
    final c = _controller;
    if (_isDisposed || c == null || !c.value.isInitialized) return;
    await c.setFocusPoint(normalizedPoint);
  }

  @override
  Future<String> takePicture() async {
    final c = _controller;
    if (_isDisposed || c == null || !c.value.isInitialized) {
      throw CameraException('NOT_READY', 'Kamera belum siap.');
    }
    final file = await c.takePicture();
    return file.path;
  }

  @override
  Widget buildPreview() {
    final c = _controller;
    if (_isDisposed || c == null || !c.value.isInitialized) {
      return const ColoredBox(color: AppTheme.deepInk);
    }
    return CameraPreview(c);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    final old = _controller;
    _controller = null;
    if (old != null) {
      await old.dispose();
    }
  }
}

/// Layar kamera custom bergaya Frosted Optical Studio (DESIGN.md monokrom).
class CustomCameraScreen extends StatefulWidget {
  final Future<PermissionStatus> Function()? requestCameraPermission;
  final Future<String?> Function()? pickGalleryImage;
  final Future<bool> Function()? openAppSettingsAction;
  final CameraSessionAdapter Function()? adapterFactory;
  final Widget Function(String imagePath, bool fromCamera)? previewCropBuilder;
  final WidgetBuilder? addExpenseBuilder;

  const CustomCameraScreen({
    super.key,
    this.requestCameraPermission,
    this.pickGalleryImage,
    this.openAppSettingsAction,
    this.adapterFactory,
    this.previewCropBuilder,
    this.addExpenseBuilder,
  });

  @override
  State<CustomCameraScreen> createState() => _CustomCameraScreenState();
}

class _CustomCameraScreenState extends State<CustomCameraScreen>
    with WidgetsBindingObserver {
  CameraSessionAdapter? _adapter;
  bool _isInitializing = true;
  bool _hasFallback = false;
  String? _fallbackReason;
  bool _isCapturing = false;
  bool _isReleasingCamera = false;
  FlashMode _flashMode = FlashMode.auto;
  Offset? _focusIndicator;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _releaseAdapter();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _releaseAdapter();
    } else if (state == AppLifecycleState.resumed) {
      final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
      if (isCurrent && !_hasFallback && !(_adapter?.isInitialized ?? false)) {
        _initCamera();
      }
    }
  }

  Future<void> _releaseAdapter() async {
    final current = _adapter;
    if (current == null) return;
    _adapter = null;
    // Hentikan render CameraPreview lebih dulu sebelum controller di-dispose
    // agar rebuild yang masih tertunda tidak memanggil buildPreview().
    if (mounted && !_disposed) {
      setState(() => _isReleasingCamera = true);
    }
    try {
      await current.dispose();
    } catch (error) {
      AppLogger.debug('OCR', 'Gagal melepas kamera', error);
    } finally {
      if (mounted && !_disposed) {
        setState(() => _isReleasingCamera = false);
      }
    }
  }

  Future<void> _initCamera() async {
    if (!mounted || _disposed) return;
    setState(() {
      _isInitializing = true;
      _isReleasingCamera = false;
      _hasFallback = false;
      _fallbackReason = null;
    });

    CameraSessionAdapter? adapter;
    try {
      final status =
          await (widget.requestCameraPermission ??
              () => Permission.camera.request())();
      if (!mounted || _disposed) return;

      if (!status.isGranted && !status.isLimited) {
        setState(() {
          _isInitializing = false;
          _hasFallback = true;
          _fallbackReason =
              status.isPermanentlyDenied
                  ? 'Izin kamera ditolak permanen. Buka Pengaturan untuk mengaktifkan, atau pilih foto struk dari galeri.'
                  : 'Aktifkan izin kamera di Pengaturan, atau langsung pilih foto struk dari galeri perangkatmu.';
        });
        return;
      }

      adapter = (widget.adapterFactory ?? _PluginCameraSessionAdapter.new)();
      _adapter = adapter;
      await adapter.initialize();
      if (!mounted ||
          _disposed ||
          !identical(_adapter, adapter)) {
        await adapter.dispose();
        return;
      }
      setState(() {
        _isInitializing = false;
        _hasFallback = false;
      });
    } on CameraException catch (error) {
      if (!mounted || _disposed) return;
      if (adapter != null && !identical(_adapter, adapter)) return;
      AppLogger.warn('OCR', 'CameraException: ${error.code}');
      await _releaseAdapter();
      if (!mounted || _disposed) return;
      setState(() {
        _isInitializing = false;
        _hasFallback = true;
        _fallbackReason =
            'Kamera belum siap digunakan. Coba lagi atau pilih foto struk dari galeri.';
      });
    } catch (error) {
      if (!mounted || _disposed) return;
      if (adapter != null && !identical(_adapter, adapter)) return;
      AppLogger.warn('OCR', 'Gagal inisialisasi kamera', error);
      await _releaseAdapter();
      if (!mounted || _disposed) return;
      setState(() {
        _isInitializing = false;
        _hasFallback = true;
        _fallbackReason =
            'Kamera tidak dapat diakses saat ini. Pilih foto struk dari galeri.';
      });
    }
  }

  Future<void> _capturePhoto() async {
    final adapter = _adapter;
    if (_isCapturing ||
        _isReleasingCamera ||
        adapter == null ||
        !adapter.isInitialized) {
      return;
    }
    setState(() => _isCapturing = true);
    try {
      final path = await adapter.takePicture();
      if (!mounted || _disposed) return;
      await _navigateToPreview(path, fromCamera: true);
    } catch (error) {
      AppLogger.warn('OCR', 'Gagal menjepret struk', error);
      if (mounted && !_disposed) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Gagal mengambil foto. Coba jepret ulang.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isCapturing || _isReleasingCamera) return;
    setState(() => _isCapturing = true);
    try {
      final path = await (widget.pickGalleryImage ?? _defaultGalleryPicker)();
      if (!mounted || _disposed) return;
      if (path == null || path.trim().isEmpty) {
        setState(() => _isCapturing = false);
        return;
      }
      await _navigateToPreview(path, fromCamera: false);
    } catch (error) {
      AppLogger.warn('OCR', 'Gagal memilih foto dari galeri', error);
      if (mounted && !_disposed) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Gagal membuka galeri. Coba lagi.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  static Future<String?> _defaultGalleryPicker() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    return file?.path;
  }

  Future<void> _navigateToPreview(
    String imagePath, {
    required bool fromCamera,
  }) async {
    if (!mounted || _disposed) return;
    // Jangan lepas controller di sini: CameraPreview masih bisa rebuild selama
    // transisi route. Biarkan dispose layar membersihkan adapter setelah
    // halaman benar-benar keluar.
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder:
            (_) =>
                widget.previewCropBuilder?.call(imagePath, fromCamera) ??
                ReceiptPreviewCropScreen(
                  imagePath: imagePath,
                  fromCamera: fromCamera,
                ),
      ),
    );
  }

  Future<void> _cycleFlash() async {
    final next = switch (_flashMode) {
      FlashMode.auto => FlashMode.always,
      FlashMode.always => FlashMode.off,
      _ => FlashMode.auto,
    };
    setState(() => _flashMode = next);
    try {
      await _adapter?.setFlashMode(next);
    } catch (_) {}
  }

  Future<void> _handleTapFocus(
    TapDownDetails details,
    BoxConstraints constraints,
  ) async {
    final w = constraints.maxWidth;
    final h = constraints.maxHeight;
    if (w <= 0 || h <= 0) return;
    final dx = (details.localPosition.dx / w).clamp(0.0, 1.0);
    final dy = (details.localPosition.dy / h).clamp(0.0, 1.0);
    setState(() => _focusIndicator = details.localPosition);
    try {
      await _adapter?.setFocusPoint(Offset(dx, dy));
    } catch (_) {}
  }

  void _goManualEntry() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            widget.addExpenseBuilder ??
            (_) => const AddExpenseScreen(initialTransactionType: 'expense'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_hasFallback) {
      return Scaffold(
        backgroundColor: AppTheme.scaffoldBg,
        body: CameraFallbackView(
          reasonMessage: _fallbackReason,
          onPickGallery: _pickFromGallery,
          onOpenSettings: () async {
            await (widget.openAppSettingsAction ?? openAppSettings)();
          },
          onManualEntry: _goManualEntry,
        ),
      );
    }

    final isOfflineOnly = context.select<SettingsProvider?, bool>(
      (s) => s?.ocrOfflineOnly ?? false,
    );

    final adapter = _adapter;
    final canRenderPreview =
        !_isInitializing &&
        !_isReleasingCamera &&
        adapter != null &&
        adapter.isInitialized;

    return Scaffold(
      backgroundColor: AppTheme.deepInk,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _handleTapFocus(details, constraints),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!canRenderPreview)
                  ColoredBox(
                    color: AppTheme.deepInk,
                    child:
                        _isInitializing && !_isReleasingCamera
                            ? const Center(
                              child: CircularProgressIndicator(
                                color: AppTheme.white,
                                strokeWidth: 2.5,
                              ),
                            )
                            : null,
                  )
                else
                  ClipRect(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        child: adapter.buildPreview(),
                      ),
                    ),
                  ),

                // Vignette & 4 corner brackets monokrom putih (tanpa neon)
                IgnorePointer(
                  child: CustomPaint(painter: _ViewfinderBracketsPainter()),
                ),

                if (_focusIndicator != null)
                  Positioned(
                    left: _focusIndicator!.dx - 18,
                    top: _focusIndicator!.dy - 18,
                    child: IgnorePointer(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.72),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),

                // Top floating frosted controls
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _FrostedCircleIcon(
                            key: const Key('camera_close_btn'),
                            icon: HugeIcons.strokeRoundedCancel01,
                            label: 'Tutup',
                            onTap: () => Navigator.maybePop(context),
                          ),
                          Flexible(
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.deepInk.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: const Text(
                                'Posisikan struk dalam bingkai',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.white,
                                ),
                              ),
                            ),
                          ),
                          _FrostedCircleIcon(
                            key: const Key('camera_flash_btn'),
                            icon: HugeIcons.strokeRoundedAlert02,
                            label:
                                _flashMode == FlashMode.always
                                    ? 'Flash Aktif'
                                    : _flashMode == FlashMode.off
                                    ? 'Flash Mati'
                                    : 'Flash Auto',
                            badgeText:
                                _flashMode == FlashMode.always
                                    ? 'ON'
                                    : _flashMode == FlashMode.off
                                    ? 'OFF'
                                    : 'A',
                            onTap: _cycleFlash,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom translucent dock (tanpa BackdropFilter agar preview kamera tetap 60fps)
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.deepInk.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _DockActionButton(
                              key: const Key('camera_gallery_btn'),
                              icon: HugeIcons.strokeRoundedFile01,
                              label: 'Galeri',
                              onTap: _pickFromGallery,
                            ),
                            TactilePress(
                              key: const Key('camera_shutter_btn'),
                              pressedScale: TactilePress.buttonScale,
                              enableHaptic: true,
                              onTap: _capturePhoto,
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppTheme.white,
                                    width: 3,
                                  ),
                                ),
                                padding: const EdgeInsets.all(5),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color:
                                        _isCapturing
                                            ? Colors.white.withValues(
                                              alpha: 0.65,
                                            )
                                            : AppTheme.white,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            _DockActionButton(
                              icon: HugeIcons.strokeRoundedAnalytics01,
                              label: isOfflineOnly ? 'Lokal' : 'AI + Lokal',
                              onTap: () {},
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FrostedCircleIcon extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final String? badgeText;
  final VoidCallback onTap;

  const _FrostedCircleIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white.withValues(alpha: 0.16),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                HugeIcon(
                  icon: icon,
                  color: AppTheme.white,
                  size: 18,
                  strokeWidth: 1.8,
                ),
                if (badgeText != null)
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Text(
                      badgeText!,
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockActionButton extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback onTap;

  const _DockActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: Center(
              child: HugeIcon(
                icon: icon,
                color: AppTheme.white,
                size: 20,
                strokeWidth: 1.7,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppTheme.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewfinderBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final horizontalInset = 32.0;
    final topInset = size.height * 0.18;
    final bottomInset = size.height * 0.25;
    final frameRect = Rect.fromLTRB(
      horizontalInset,
      topInset,
      size.width - horizontalInset,
      size.height - bottomInset,
    );

    final scrimPaint =
        Paint()..color = AppTheme.deepInk.withValues(alpha: 0.54);
    final outerPath =
        Path()
          ..addRect(Offset.zero & size)
          ..addRRect(
            RRect.fromRectAndRadius(frameRect, const Radius.circular(12)),
          )
          ..fillType = PathFillType.evenOdd;
    canvas.drawPath(outerPath, scrimPaint);

    final bracketPaint =
        Paint()
          ..color = AppTheme.white
          ..strokeWidth = 2.8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

    const leg = 26.0;
    const r = 8.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.left, frameRect.top + leg)
        ..lineTo(frameRect.left, frameRect.top + r)
        ..quadraticBezierTo(
          frameRect.left,
          frameRect.top,
          frameRect.left + r,
          frameRect.top,
        )
        ..lineTo(frameRect.left + leg, frameRect.top),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.right - leg, frameRect.top)
        ..lineTo(frameRect.right - r, frameRect.top)
        ..quadraticBezierTo(
          frameRect.right,
          frameRect.top,
          frameRect.right,
          frameRect.top + r,
        )
        ..lineTo(frameRect.right, frameRect.top + leg),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.left, frameRect.bottom - leg)
        ..lineTo(frameRect.left, frameRect.bottom - r)
        ..quadraticBezierTo(
          frameRect.left,
          frameRect.bottom,
          frameRect.left + r,
          frameRect.bottom,
        )
        ..lineTo(frameRect.left + leg, frameRect.bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(frameRect.right - leg, frameRect.bottom)
        ..lineTo(frameRect.right - r, frameRect.bottom)
        ..quadraticBezierTo(
          frameRect.right,
          frameRect.bottom,
          frameRect.right,
          frameRect.bottom - r,
        )
        ..lineTo(frameRect.right, frameRect.bottom - leg),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
