import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/features/scan/screens/custom_camera_screen.dart';
import 'package:money_tracker/features/scan/screens/scan_receipt_screen.dart';
import 'package:money_tracker/services/receipt_image_processor.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

import '../widgets/receipt_crop_overlay.dart';

/// Layar Preview & Crop singkat bergaya Soft Glassmorphism sebelum Optical OCR.
class ReceiptPreviewCropScreen extends StatefulWidget {
  final String imagePath;
  final bool fromCamera;
  final Future<ReceiptCropResult> Function(ReceiptCropRequest request)?
  imageProcessor;
  final WidgetBuilder? cameraScreenBuilder;
  final Widget Function(String path, bool isTemporary)? scanScreenBuilder;
  final WidgetBuilder? previewImageBuilder;

  const ReceiptPreviewCropScreen({
    super.key,
    required this.imagePath,
    required this.fromCamera,
    this.imageProcessor,
    this.cameraScreenBuilder,
    this.scanScreenBuilder,
    this.previewImageBuilder,
  });

  @override
  State<ReceiptPreviewCropScreen> createState() =>
      _ReceiptPreviewCropScreenState();
}

class _ReceiptPreviewCropScreenState extends State<ReceiptPreviewCropScreen> {
  late Rect _cropRect;
  int _quarterTurns = 0;
  int _visualTurns = 0;
  bool _isProcessing = false;
  bool _leavingForward = false;

  Rect get _defaultRect =>
      widget.fromCamera
          ? const Rect.fromLTRB(0.08, 0.08, 0.92, 0.92)
          : const Rect.fromLTRB(0.04, 0.04, 0.96, 0.96);

  @override
  void initState() {
    super.initState();
    _cropRect = _defaultRect;
  }

  @override
  void dispose() {
    if (!_leavingForward) {
      unawaited(
        ReceiptImageProcessor.safeDeleteIfTemporary(
          widget.imagePath,
          isTemporary: widget.fromCamera,
        ),
      );
    }
    super.dispose();
  }

  void _rotate90() {
    if (_isProcessing) return;
    setState(() {
      _visualTurns += 1;
      _quarterTurns = _visualTurns % 4;
    });
  }

  void _resetCrop() {
    if (_isProcessing) return;
    setState(() {
      _cropRect = _defaultRect;
      _quarterTurns = 0;
      _visualTurns = 0;
    });
  }

  Future<void> _retake() async {
    if (_isProcessing) return;
    _leavingForward = true;
    await ReceiptImageProcessor.safeDeleteIfTemporary(
      widget.imagePath,
      isTemporary: widget.fromCamera,
    );
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            widget.cameraScreenBuilder ?? (_) => const CustomCameraScreen(),
      ),
    );
  }

  Future<void> _processAndContinue() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final result = await (widget.imageProcessor ??
        ReceiptImageProcessor.process)(
      ReceiptCropRequest(
        sourcePath: widget.imagePath,
        normalizedRect: _cropRect,
        quarterTurns: _quarterTurns,
        sourceIsTemporary: widget.fromCamera,
      ),
    );

    if (!mounted) {
      await ReceiptImageProcessor.safeDeleteIfTemporary(
        result.outputPath,
        isTemporary: result.isTemporaryFile,
      );
      return;
    }

    _leavingForward = true;
    if (widget.fromCamera && result.outputPath != widget.imagePath) {
      await ReceiptImageProcessor.safeDeleteIfTemporary(
        widget.imagePath,
        isTemporary: true,
      );
    }
    if (!mounted) return;

    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            (_) =>
                widget.scanScreenBuilder?.call(
                  result.outputPath,
                  result.isTemporaryFile,
                ) ??
                ScanReceiptScreen(
                  initialImagePath: result.outputPath,
                  isTemporaryImage: result.isTemporaryFile,
                ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      body: PastelMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  children: [
                    _GlassCircleButton(
                      key: const Key('preview_close_btn'),
                      icon: HugeIcons.strokeRoundedArrowLeft02,
                      tooltip: 'Tutup',
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Sesuaikan Struk',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.deepInk,
                        ),
                      ),
                    ),
                    _GlassCircleButton(
                      key: const Key('preview_rotate_btn'),
                      icon: HugeIcons.strokeRoundedRefresh01,
                      tooltip: 'Putar 90 derajat',
                      onTap: _rotate90,
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      key: const Key('preview_reset_btn'),
                      onTap: _resetCrop,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.94),
                          ),
                        ),
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.deepInk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: GlassCard(
                    padding: const EdgeInsets.all(10),
                    borderRadius: 24,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        color: const Color(0xFF1D2230),
                        width: double.infinity,
                        height: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            AnimatedRotation(
                              key: const Key('preview_animated_rotation'),
                              turns: _visualTurns * 0.25,
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.normal,
                              ),
                              curve: AppMotion.smoothOut,
                              child:
                                  widget.previewImageBuilder?.call(context) ??
                                  Image.file(
                                    File(widget.imagePath),
                                    fit: BoxFit.contain,
                                    cacheWidth: 1080,
                                    errorBuilder:
                                        (_, __, ___) => const Center(
                                          child: Text(
                                            'Pratinjau tidak tersedia',
                                            style: TextStyle(
                                              color: AppTheme.white,
                                            ),
                                          ),
                                        ),
                                  ),
                            ),
                            ReceiptCropOverlay(
                              normalizedRect: _cropRect,
                              onChanged:
                                  (rect) => setState(() => _cropRect = rect),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          key: const Key('preview_retake_btn'),
                          onPressed: _isProcessing ? null : _retake,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.72,
                            ),
                            foregroundColor: AppTheme.deepInk,
                            side: BorderSide(
                              color: AppTheme.deepInk.withValues(alpha: 0.14),
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Foto Ulang',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          key: const Key('preview_process_btn'),
                          onPressed: _isProcessing ? null : _processAndContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.deepInk,
                            foregroundColor: AppTheme.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          child:
                              _isProcessing
                                  ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.white,
                                    ),
                                  )
                                  : const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Proses Struk',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String tooltip;
  final VoidCallback onTap;

  const _GlassCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.72),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
            ),
            child: Center(
              child: HugeIcon(
                icon: icon,
                color: AppTheme.deepInk,
                size: 18,
                strokeWidth: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
