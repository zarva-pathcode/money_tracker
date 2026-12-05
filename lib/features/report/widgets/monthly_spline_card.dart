import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/week_bucket_helper.dart';

/// Titik data mingguan untuk [MonthlySplineCard].
class WeeklySplinePoint {
  final String label;
  final double amount;

  const WeeklySplinePoint({required this.label, required this.amount});
}

/// Grafik Spline Area Cashflow Bulanan (60-30-10 Electric Cobalt):
/// mengelompokkan pengeluaran operasional periode ke 4 minggu (Mg 1..Mg 4),
/// menampilkan kurva Monotonic Cubic Hermite halus tanpa overshoot,
/// garis grid horizontal tipis, garis panduan vertikal, dan callout pill interaktif.
class MonthlySplineCard extends StatefulWidget {
  final double netFlow;
  final double expenseTotal;
  final List<Expense> expenses;
  final double? previousExpenseTotal;
  final DateTime? periodStart;

  const MonthlySplineCard({
    super.key,
    required this.netFlow,
    required this.expenseTotal,
    required this.expenses,
    this.previousExpenseTotal,
    this.periodStart,
  });

  /// Mengelompokkan transaksi pengeluaran operasional (non-Tabungan) ke 5
  /// bucket minggu memakai aturan [WeekBucketHelper].
  static List<WeeklySplinePoint> bucketWeeklyExpenses(
    List<Expense> expenses, {
    DateTime? periodStart,
  }) {
    final start =
        periodStart ??
        (expenses.isEmpty
            ? DateTime(2000, 1, 1)
            : DateTime(expenses.first.date.year, expenses.first.date.month, 1));
    final buckets = WeekBucketHelper.summarize(expenses, periodStart: start);
    return List.generate(
      buckets.length,
      (i) =>
          WeeklySplinePoint(label: 'Mg ${i + 1}', amount: buckets[i].expense),
    );
  }

  @override
  State<MonthlySplineCard> createState() => _MonthlySplineCardState();
}

class _MonthlySplineCardState extends State<MonthlySplineCard> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant MonthlySplineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expenseTotal != widget.expenseTotal ||
        oldWidget.expenses.length != widget.expenses.length ||
        oldWidget.periodStart != widget.periodStart) {
      _selectedIndex = null;
    }
  }

  String _formatCompactRp(double value) {
    if (!value.isFinite || value <= 0) return 'Rp 0';
    if (value >= 1e9) {
      final s = (value / 1e9).toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp ${s.endsWith(',0') ? s.substring(0, s.length - 2) : s}M';
    }
    if (value >= 1e6) {
      final s = (value / 1e6).toStringAsFixed(1).replaceAll('.', ',');
      return 'Rp ${s.endsWith(',0') ? s.substring(0, s.length - 2) : s}jt';
    }
    if (value >= 1e3) {
      return 'Rp ${(value / 1e3).round()}rb';
    }
    return 'Rp ${value.round()}';
  }

  void _selectIndex(int index) {
    final clamped = index.clamp(0, WeekBucketHelper.bucketCount - 1);
    if (_selectedIndex == clamped) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = clamped);
  }

  void _selectNearest(double localX, double totalWidth, int pointCount) {
    const padX = 8.0;
    final plotW = math.max(1.0, totalWidth - padX * 2);
    final rel = ((localX - padX) / plotW).clamp(0.0, 1.0);
    _selectIndex((rel * (pointCount - 1)).round());
  }

  @override
  Widget build(BuildContext context) {
    final points = MonthlySplineCard.bucketWeeklyExpenses(
      widget.expenses,
      periodStart: widget.periodStart,
    );
    final hasAny = points.any((p) => p.amount > 0);
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final isSurplus = widget.netFlow >= 0;

    // Badge perbandingan vs bulan sebelumnya jika tersedia, fallback ke Surplus/Defisit
    final prev = widget.previousExpenseTotal;
    final String badgeText;
    final Color badgeBg;
    final Color badgeFg;
    if (prev != null && prev > 0 && widget.expenseTotal.isFinite) {
      final deltaPct = (((widget.expenseTotal - prev) / prev) * 100).round();
      if (deltaPct <= 0) {
        badgeText = '↓ ${deltaPct.abs()}% Hemat';
        badgeBg = AppTheme.emeraldTint;
        badgeFg = AppTheme.emeraldPositive;
      } else {
        badgeText = '↑ $deltaPct% Naik';
        badgeBg = AppTheme.redTint;
        badgeFg = AppTheme.redDanger;
      }
    } else {
      badgeText = isSurplus ? 'Surplus' : 'Defisit';
      badgeBg = isSurplus ? AppTheme.emeraldTint : AppTheme.redTint;
      badgeFg = isSurplus ? AppTheme.emeraldPositive : AppTheme.redDanger;
    }

    int peakIndex = 0;
    if (hasAny) {
      for (int i = 1; i < points.length; i++) {
        if (points[i].amount > points[peakIndex].amount) {
          peakIndex = i;
        }
      }
    }
    final activeIndex = (_selectedIndex ?? peakIndex).clamp(
      0,
      points.length - 1,
    );
    final activePoint = points[activeIndex];
    final alignX =
        points.length <= 1
            ? 0.0
            : -1.0 + (2.0 * activeIndex / (points.length - 1));

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Arus Kas Operasional',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slateText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: badgeFg,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${isSurplus ? '+' : ''}${currency.format(widget.netFlow)}',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: isSurplus ? AppTheme.deepInk : AppTheme.redDanger,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!hasAny)
            const SizedBox(
              height: 124,
              child: Center(
                child: Text(
                  'Belum ada arus kas di periode ini',
                  style: TextStyle(fontSize: 12, color: AppTheme.mutedText),
                ),
              ),
            )
          else ...[
            // Pill gelap mengambang di atas titik aktif, di-clamp aman oleh AnimatedAlign
            AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment(alignX, 0),
              child: Container(
                key: const ValueKey('spline_callout_pill'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.deepInk,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.deepInk.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  '${activePoint.label} · ${_formatCompactRp(activePoint.amount)}',
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.white,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 108,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown:
                        (d) => _selectNearest(
                          d.localPosition.dx,
                          constraints.maxWidth,
                          points.length,
                        ),
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, 108),
                      painter: _MonthlySplinePainter(
                        points: points,
                        activeIndex: activeIndex,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(points.length, (i) {
                  final isSelected = i == activeIndex;
                  return InkWell(
                    onTap: () => _selectIndex(i),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 3,
                      ),
                      child: Text(
                        points[i].label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color:
                              isSelected
                                  ? AppTheme.electricCobalt
                                  : AppTheme.mutedText,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthlySplinePainter extends CustomPainter {
  final List<WeeklySplinePoint> points;
  final int activeIndex;

  _MonthlySplinePainter({required this.points, required this.activeIndex});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 32 || size.height <= 24) return;

    const padX = 8.0;
    const padTop = 10.0;
    const padBottom = 6.0;
    final baselineY = size.height - padBottom;
    final plotW = size.width - padX * 2;
    final plotH = baselineY - padTop;

    // 3 garis grid horizontal tipis dan samar di belakang kurva
    final gridPaint =
        Paint()
          ..color = AppTheme.trackNeutral.withValues(alpha: 0.35)
          ..strokeWidth = 0.75;
    for (final y in [padTop, padTop + plotH * 0.5, baselineY]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    double maxVal = 0;
    for (final p in points) {
      if (p.amount > maxVal) maxVal = p.amount;
    }
    if (maxVal <= 0) return;

    final scaleMax = maxVal * 1.08;
    final count = points.length;
    final stepX = plotW / (count - 1);
    final xs = List<double>.generate(count, (i) => padX + stepX * i);
    final ys = List<double>.generate(count, (i) {
      final norm = (points[i].amount / scaleMax).clamp(0.0, 1.0);
      return baselineY - plotH * norm;
    });

    // Hitung tangen Fritsch-Carlson Monotonic Cubic Hermite agar tidak overshoot
    final d = List<double>.generate(
      count - 1,
      (i) => (ys[i + 1] - ys[i]) / stepX,
    );
    final m = List<double>.filled(count, 0.0);
    m[0] = d[0];
    m[count - 1] = d[count - 2];
    for (int i = 1; i < count - 1; i++) {
      if (d[i - 1] * d[i] <= 0) {
        m[i] = 0.0;
      } else {
        m[i] = (d[i - 1] + d[i]) / 2.0;
      }
    }
    for (int i = 0; i < count - 1; i++) {
      if (d[i].abs() < 1e-9) {
        m[i] = 0.0;
        m[i + 1] = 0.0;
      } else {
        final alpha = m[i] / d[i];
        final beta = m[i + 1] / d[i];
        final sq = alpha * alpha + beta * beta;
        if (sq > 9.0) {
          final tau = 3.0 / math.sqrt(sq);
          m[i] *= tau;
          m[i + 1] *= tau;
        }
      }
    }

    final strokePath = Path()..moveTo(xs[0], ys[0]);
    for (int i = 0; i < count - 1; i++) {
      final c1x = xs[i] + stepX / 3.0;
      final c1y = (ys[i] + m[i] * stepX / 3.0).clamp(padTop * 0.5, baselineY);
      final c2x = xs[i + 1] - stepX / 3.0;
      final c2y = (ys[i + 1] - m[i + 1] * stepX / 3.0).clamp(
        padTop * 0.5,
        baselineY,
      );
      strokePath.cubicTo(c1x, c1y, c2x, c2y, xs[i + 1], ys[i + 1]);
    }

    final fillPath =
        Path.from(strokePath)
          ..lineTo(xs.last, baselineY)
          ..lineTo(xs.first, baselineY)
          ..close();

    final fillPaint =
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.electricCobalt.withValues(alpha: 0.22),
              AppTheme.electricCobalt.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, padTop, size.width, plotH));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint =
        Paint()
          ..color = AppTheme.electricCobalt
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(strokePath, linePaint);

    // Garis panduan vertikal & titik aktif
    final activePoint = Offset(xs[activeIndex], ys[activeIndex]);
    final guidePaint =
        Paint()
          ..color = AppTheme.electricCobalt.withValues(alpha: 0.30)
          ..strokeWidth = 1.4;
    canvas.drawLine(activePoint, Offset(activePoint.dx, baselineY), guidePaint);

    canvas.drawCircle(
      activePoint,
      9.5,
      Paint()..color = AppTheme.electricCobalt.withValues(alpha: 0.16),
    );
    canvas.drawCircle(activePoint, 6.2, Paint()..color = AppTheme.white);
    canvas.drawCircle(
      activePoint,
      4.2,
      Paint()..color = AppTheme.electricCobalt,
    );
  }

  @override
  bool shouldRepaint(covariant _MonthlySplinePainter oldDelegate) {
    return oldDelegate.activeIndex != activeIndex ||
        oldDelegate.points != points;
  }
}
