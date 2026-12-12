import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

double _sanitizeUnit(double value) {
  if (value.isNaN || value.isInfinite || value <= 0) return 0.0;
  if (value >= 1.0) return 1.0;
  return value;
}

/// Busur semi-lingkaran 180° untuk Jatah Harian Dinamis di tab Anggaran,
/// lengkap dengan titik penanda posisi hari berjalan ([pacingProgress]).
class BudgetArcGauge extends StatelessWidget {
  final double progress;
  final double pacingProgress;
  final String centerValue;
  final String centerSubtitle;
  final double size;

  const BudgetArcGauge({
    super.key,
    required this.progress,
    required this.pacingProgress,
    required this.centerValue,
    required this.centerSubtitle,
    this.size = 196,
  });

  @override
  Widget build(BuildContext context) {
    final safeProgress = _sanitizeUnit(progress);
    final safePacing = _sanitizeUnit(pacingProgress);
    final accentColor =
        safeProgress >= 1.0
            ? AppTheme.redDanger
            : (safeProgress >= 0.85
                ? AppTheme.amberWarning
                : AppTheme.electricCobalt);

    final duration = AppMotion.resolveDuration(context, AppMotion.slow);

    return SizedBox(
      width: size,
      height: size * 0.62,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: safeProgress),
              duration: duration,
              curve: AppMotion.smoothOut,
              builder: (context, animatedProgress, _) {
                return CustomPaint(
                  size: Size(size, size * 0.56),
                  painter: _BudgetArcPainter(
                    progress: animatedProgress,
                    pacingProgress: safePacing,
                    accentColor: accentColor,
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SizedBox(
              width: size * 0.62,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      centerValue,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.deepInk,
                        letterSpacing: -0.6,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    centerSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetArcPainter extends CustomPainter {
  final double progress;
  final double pacingProgress;
  final Color accentColor;

  _BudgetArcPainter({
    required this.progress,
    required this.pacingProgress,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 16.0;
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint =
        Paint()
          ..color = AppTheme.trackNeutral
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    if (progress > 0) {
      final totalSweep = math.pi * progress;
      final tipFraction = math.min(0.16, progress);
      final inkSweep = math.pi * (progress - tipFraction).clamp(0.0, 1.0);

      if (inkSweep > 0) {
        final inkPaint =
            Paint()
              ..color = AppTheme.deepInk
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeCap = StrokeCap.butt;
        canvas.drawArc(rect, math.pi, inkSweep, false, inkPaint);
      }

      final accentPaint =
          Paint()
            ..color = accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        math.pi + inkSweep,
        totalSweep - inkSweep,
        false,
        accentPaint,
      );
    }

    // Titik penanda hari berjalan pada periode
    final angle = math.pi + (math.pi * pacingProgress);
    final dotCenter = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(dotCenter, 6.5, Paint()..color = AppTheme.white);
    canvas.drawCircle(dotCenter, 4.2, Paint()..color = accentColor);
  }

  @override
  bool shouldRepaint(covariant _BudgetArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.pacingProgress != pacingProgress ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Cincin progres melingkar untuk kartu Target Impian.
class RadialGoalRing extends StatelessWidget {
  final double progress;
  final Color color;
  final String label;
  final double size;
  final double strokeWidth;

  const RadialGoalRing({
    super.key,
    required this.progress,
    required this.color,
    required this.label,
    this.size = 62,
    this.strokeWidth = 6.5,
  });

  @override
  Widget build(BuildContext context) {
    final safe = _sanitizeUnit(progress);
    final duration = AppMotion.resolveDuration(context, AppMotion.slow);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: safe),
              duration: duration,
              curve: AppMotion.smoothOut,
              builder: (context, animatedProgress, _) {
                return CustomPaint(
                  size: Size(size, size),
                  painter: _RadialRingPainter(
                    progress: animatedProgress,
                    color: color,
                    strokeWidth: strokeWidth,
                  ),
                );
              },
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.deepInk,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _RadialRingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (size.width - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = AppTheme.trackNeutral
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadialRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

/// Progress bar modern dengan garis penanda vertikal kecil posisi pacing hari ini.
class PacingProgressBar extends StatelessWidget {
  final double progress;
  final double? pacingProgress;
  final Color color;
  final Color trackColor;
  final double height;

  const PacingProgressBar({
    super.key,
    required this.progress,
    this.pacingProgress,
    required this.color,
    this.trackColor = AppTheme.trackNeutral,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final safeProgress = _sanitizeUnit(progress);
    final safePacing =
        pacingProgress == null ? null : _sanitizeUnit(pacingProgress!);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
        final markerLeft =
            safePacing != null
                ? (width * safePacing - 1.25)
                    .clamp(0.0, math.max(0.0, width - 2.5))
                    .toDouble()
                : null;

        return SizedBox(
          height: height + 6,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: height,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
              if (safeProgress > 0 && width > 0)
                RepaintBoundary(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: safeProgress),
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.slow,
                    ),
                    curve: AppMotion.smoothOut,
                    builder: (context, animatedProgress, _) {
                      final fillWidth =
                          animatedProgress <= 0
                              ? 0.0
                              : math.min(
                                width,
                                math.max(height, width * animatedProgress),
                              );
                      return Container(
                        key: const ValueKey('pacing_progress_fill'),
                        width: fillWidth,
                        height: height,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(height / 2),
                        ),
                      );
                    },
                  ),
                ),
              if (markerLeft != null && width > 8)
                Positioned(
                  left: markerLeft,
                  child: Container(
                    width: 2.5,
                    height: height + 6,
                    decoration: BoxDecoration(
                      color: AppTheme.deepInk,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Satu segmen data untuk [SegmentedSplitBar].
class SplitSegment {
  final double value;
  final Color color;
  final String label;

  const SplitSegment({
    required this.value,
    required this.color,
    required this.label,
  });
}

/// Bar komposisi multi-segmen membulat untuk Wealth Split & Goal Composition.
class SegmentedSplitBar extends StatelessWidget {
  final List<SplitSegment> segments;
  final double height;
  final Color emptyColor;

  const SegmentedSplitBar({
    super.key,
    required this.segments,
    this.height = 12,
    this.emptyColor = AppTheme.trackNeutral,
  });

  @override
  Widget build(BuildContext context) {
    final valid =
        segments
            .where((s) => !s.value.isNaN && !s.value.isInfinite && s.value > 0)
            .toList();
    final total = valid.fold<double>(0, (sum, s) => sum + s.value);

    if (valid.isEmpty || total <= 0) {
      return Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: emptyColor,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      );
    }

    final duration = AppMotion.resolveDuration(context, AppMotion.slow);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: duration,
        curve: AppMotion.smoothOut,
        builder: (context, factor, child) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(height / 2),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: factor.clamp(0.001, 1.0),
              child: child,
            ),
          );
        },
        child: Row(
          children: [
            for (int i = 0; i < valid.length; i++) ...[
              Expanded(
                flex: math.max(1, ((valid[i].value / total) * 1000).round()),
                child: Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: valid[i].color,
                    borderRadius: BorderRadius.circular(height / 2),
                  ),
                ),
              ),
              if (i < valid.length - 1) const SizedBox(width: 4),
            ],
          ],
        ),
      ),
    );
  }
}
