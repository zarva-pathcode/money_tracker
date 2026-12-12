import 'package:flutter/material.dart';
import 'package:money_tracker/services/receipt_image_processor.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Overlay crop 4-sudut pure-Flutter bergaya monokrom Soft Glassmorphism.
class ReceiptCropOverlay extends StatefulWidget {
  final Rect normalizedRect;
  final ValueChanged<Rect> onChanged;

  const ReceiptCropOverlay({
    super.key,
    required this.normalizedRect,
    required this.onChanged,
  });

  @override
  State<ReceiptCropOverlay> createState() => _ReceiptCropOverlayState();
}

enum _CropCorner { topLeft, topRight, bottomLeft, bottomRight }

class _ReceiptCropOverlayState extends State<ReceiptCropOverlay> {
  _CropCorner? _activeCorner;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        if (w <= 0 || h <= 0) return const SizedBox.shrink();

        final cropRect = Rect.fromLTRB(
          widget.normalizedRect.left * w,
          widget.normalizedRect.top * h,
          widget.normalizedRect.right * w,
          widget.normalizedRect.bottom * h,
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: CustomPaint(
                painter: _CropMaskPainter(
                  cropRect: cropRect,
                  showGrid: _activeCorner != null,
                ),
              ),
            ),
            _buildCornerHandle(
              corner: _CropCorner.topLeft,
              x: cropRect.left,
              y: cropRect.top,
              width: w,
              height: h,
            ),
            _buildCornerHandle(
              corner: _CropCorner.topRight,
              x: cropRect.right,
              y: cropRect.top,
              width: w,
              height: h,
            ),
            _buildCornerHandle(
              corner: _CropCorner.bottomLeft,
              x: cropRect.left,
              y: cropRect.bottom,
              width: w,
              height: h,
            ),
            _buildCornerHandle(
              corner: _CropCorner.bottomRight,
              x: cropRect.right,
              y: cropRect.bottom,
              width: w,
              height: h,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCornerHandle({
    required _CropCorner corner,
    required double x,
    required double y,
    required double width,
    required double height,
  }) {
    const touchSize = 36.0;
    return Positioned(
      left: x - touchSize / 2,
      top: y - touchSize / 2,
      width: touchSize,
      height: touchSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => setState(() => _activeCorner = corner),
        onPanEnd: (_) => setState(() => _activeCorner = null),
        onPanCancel: () => setState(() => _activeCorner = null),
        onPanUpdate: (details) {
          final dx = details.delta.dx / width;
          final dy = details.delta.dy / height;
          final r = widget.normalizedRect;
          final next = switch (corner) {
            _CropCorner.topLeft => Rect.fromLTRB(
              (r.left + dx).clamp(0.0, r.right - 0.15),
              (r.top + dy).clamp(0.0, r.bottom - 0.15),
              r.right,
              r.bottom,
            ),
            _CropCorner.topRight => Rect.fromLTRB(
              r.left,
              (r.top + dy).clamp(0.0, r.bottom - 0.15),
              (r.right + dx).clamp(r.left + 0.15, 1.0),
              r.bottom,
            ),
            _CropCorner.bottomLeft => Rect.fromLTRB(
              (r.left + dx).clamp(0.0, r.right - 0.15),
              r.top,
              r.right,
              (r.bottom + dy).clamp(r.top + 0.15, 1.0),
            ),
            _CropCorner.bottomRight => Rect.fromLTRB(
              r.left,
              r.top,
              (r.right + dx).clamp(r.left + 0.15, 1.0),
              (r.bottom + dy).clamp(r.top + 0.15, 1.0),
            ),
          };
          widget.onChanged(ReceiptImageProcessor.clampNormalizedRect(next));
        },
        child: Center(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: AppTheme.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.deepInk, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepInk.withValues(alpha: 0.25),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CropMaskPainter extends CustomPainter {
  final Rect cropRect;
  final bool showGrid;

  const _CropMaskPainter({required this.cropRect, required this.showGrid});

  @override
  void paint(Canvas canvas, Size size) {
    final scrimPaint =
        Paint()..color = AppTheme.deepInk.withValues(alpha: 0.52);
    final mask =
        Path()
          ..addRect(Offset.zero & size)
          ..addRRect(
            RRect.fromRectAndRadius(cropRect, const Radius.circular(10)),
          )
          ..fillType = PathFillType.evenOdd;
    canvas.drawPath(mask, scrimPaint);

    final borderPaint =
        Paint()
          ..color = AppTheme.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(cropRect, const Radius.circular(10)),
      borderPaint,
    );

    if (showGrid) {
      final gridPaint =
          Paint()
            ..color = AppTheme.white.withValues(alpha: 0.35)
            ..strokeWidth = 1.0;
      for (int i = 1; i <= 2; i++) {
        final gx = cropRect.left + cropRect.width * (i / 3);
        final gy = cropRect.top + cropRect.height * (i / 3);
        canvas.drawLine(
          Offset(gx, cropRect.top),
          Offset(gx, cropRect.bottom),
          gridPaint,
        );
        canvas.drawLine(
          Offset(cropRect.left, gy),
          Offset(cropRect.right, gy),
          gridPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CropMaskPainter oldDelegate) {
    return oldDelegate.cropRect != cropRect || oldDelegate.showGrid != showGrid;
  }
}
