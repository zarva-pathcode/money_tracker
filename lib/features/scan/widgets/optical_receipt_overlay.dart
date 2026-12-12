import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Overlay visualisasi boundingBox MLKit nyata + sapuan optik monokrom.
///
/// Seluruh gambar diisolasi dalam [RepaintBoundary] agar animasi sapuan tetap
/// 60fps tanpa memicu rebuild widget tree di sekitarnya.
class OpticalReceiptOverlay extends StatefulWidget {
  final ReceiptOcrPreview? preview;

  const OpticalReceiptOverlay({super.key, this.preview});

  @override
  State<OpticalReceiptOverlay> createState() => _OpticalReceiptOverlayState();
}

class _OpticalReceiptOverlayState extends State<OpticalReceiptOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextReduce = AppMotion.shouldReduceMotion(context);
    _reduceMotion = nextReduce;
    if (_reduceMotion) {
      if (_sweepController.isAnimating) {
        _sweepController.stop();
      }
      _sweepController.value = 0.0;
    } else if (!_sweepController.isAnimating) {
      _sweepController.repeat();
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) {
      return RepaintBoundary(
        child: CustomPaint(
          painter: _OpticalReceiptPainter(
            preview: widget.preview,
            sweepProgress: 0.0,
            showSweep: false,
          ),
          child: const SizedBox.expand(),
        ),
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _sweepController,
        builder: (context, _) {
          return CustomPaint(
            painter: _OpticalReceiptPainter(
              preview: widget.preview,
              sweepProgress: _sweepController.value,
              showSweep: true,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _OpticalReceiptPainter extends CustomPainter {
  final ReceiptOcrPreview? preview;
  final double sweepProgress;
  final bool showSweep;

  const _OpticalReceiptPainter({
    required this.preview,
    required this.sweepProgress,
    required this.showSweep,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final currentPreview = preview;
    if (currentPreview != null && currentPreview.boxes.isNotEmpty) {
      final imageRect = _containRect(
        Size(
          currentPreview.imageWidth.toDouble(),
          currentPreview.imageHeight.toDouble(),
        ),
        size,
      );

      final neutralFill =
          Paint()..color = AppTheme.deepInk.withValues(alpha: 0.08);
      final neutralStroke =
          Paint()
            ..color = Colors.white.withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1;

      final totalFill =
          Paint()..color = AppTheme.emeraldPositive.withValues(alpha: 0.22);
      final totalStroke =
          Paint()
            ..color = AppTheme.emeraldPositive
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6;

      for (final box in currentPreview.boxes) {
        final rect = Rect.fromLTRB(
          imageRect.left + box.normalizedRect.left * imageRect.width,
          imageRect.top + box.normalizedRect.top * imageRect.height,
          imageRect.left + box.normalizedRect.right * imageRect.width,
          imageRect.top + box.normalizedRect.bottom * imageRect.height,
        );
        final rrect = RRect.fromRectAndRadius(
          rect.inflate(2),
          Radius.circular(box.isMonetaryCandidate ? 7 : 5),
        );
        if (box.isMonetaryCandidate) {
          canvas.drawRRect(rrect, totalFill);
          canvas.drawRRect(rrect, totalStroke);
        } else {
          canvas.drawRRect(rrect, neutralFill);
          canvas.drawRRect(rrect, neutralStroke);
        }
      }
    }

    if (!showSweep) return;

    // Sapuan frosted optical sweep putih-perak (tanpa warna neon).
    final sweepCenterY = size.height * sweepProgress;
    const bandHeight = 56.0;
    final bandRect = Rect.fromLTWH(
      0,
      sweepCenterY - bandHeight / 2,
      size.width,
      bandHeight,
    );
    final bandPaint =
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.32),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(bandRect);
    canvas.drawRect(bandRect, bandPaint);

    final linePaint =
        Paint()
          ..color = Colors.white.withValues(alpha: 0.90)
          ..strokeWidth = 1.8;
    canvas.drawLine(
      Offset(0, sweepCenterY),
      Offset(size.width, sweepCenterY),
      linePaint,
    );
  }

  Rect _containRect(Size imageSize, Size containerSize) {
    if (imageSize.width <= 0 || imageSize.height <= 0) {
      return Offset.zero & containerSize;
    }
    final scale = math.min(
      containerSize.width / imageSize.width,
      containerSize.height / imageSize.height,
    );
    final w = imageSize.width * scale;
    final h = imageSize.height * scale;
    return Rect.fromLTWH(
      (containerSize.width - w) / 2,
      (containerSize.height - h) / 2,
      w,
      h,
    );
  }

  @override
  bool shouldRepaint(covariant _OpticalReceiptPainter oldDelegate) {
    return oldDelegate.preview != preview ||
        oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.showSweep != showSweep;
  }
}
