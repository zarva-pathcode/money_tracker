import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Satu titik data grafik tahunan: label bulan + income + expense.
class YearlyChartData {
  final String month;
  final double expense;
  final double income;
  final int monthIndex;

  YearlyChartData({
    required this.month,
    required this.expense,
    required this.income,
    required this.monthIndex,
  });
}

class _CashFlowData {
  final String month;
  final double net;
  final double cumulative;

  _CashFlowData({
    required this.month,
    required this.net,
    required this.cumulative,
  });
}

/// Grafik Dual Rounded Bar 6 bulan terakhir (bulan aktif menyala #2563FF / #141824).
class YearlyBarChart extends StatelessWidget {
  final List<YearlyChartData> data;

  const YearlyBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final recentStart = data.length >= 6 ? data.length - 6 : 0;
    final visibleData = data.sublist(recentStart);

    final hasData = visibleData.any((d) => d.income > 0 || d.expense > 0);
    final activeMonth = DateTime.now().month;

    final totalSurplus = visibleData.fold<double>(
      0,
      (sum, d) => sum + (d.income - d.expense),
    );
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final compact = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 1,
    );
    final activePoint = visibleData.where((d) => d.monthIndex == activeMonth);
    final calloutPoint =
        activePoint.isNotEmpty
            ? activePoint.first
            : (visibleData.isNotEmpty ? visibleData.last : null);
    final calloutNet =
        calloutPoint != null ? calloutPoint.income - calloutPoint.expense : 0.0;
    final highlightedIndex = calloutPoint?.monthIndex ?? -1;
    final chartDuration = AppMotion.resolveChartAnimationMs(context);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Surplus 6 Bulan Terakhir',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppTheme.slateText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cobaltTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '6 Bulan',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.electricCobalt,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${totalSurplus >= 0 ? '+' : ''}${currency.format(totalSurplus)}',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 24,
                      letterSpacing: -0.5,
                      color:
                          totalSurplus >= 0
                              ? AppTheme.deepInk
                              : AppTheme.redDanger,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
              if (calloutPoint != null && hasData) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.deepInk,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${calloutPoint.month} · ${calloutNet >= 0 ? '+' : '-'}${compact.format(calloutNet.abs())}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.white,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 185,
            child: SfCartesianChart(
              margin: EdgeInsets.zero,
              primaryXAxis: CategoryAxis(
                majorGridLines: const MajorGridLines(width: 0),
                axisLine: const AxisLine(width: 0),
                axisLabelFormatter: (args) {
                  final isHighlighted =
                      calloutPoint != null && args.text == calloutPoint.month;
                  return ChartAxisLabel(
                    args.text,
                    TextStyle(
                      fontSize: 10,
                      fontWeight:
                          isHighlighted ? FontWeight.w800 : FontWeight.w600,
                      color:
                          isHighlighted
                              ? AppTheme.electricCobalt
                              : AppTheme.mutedText,
                    ),
                  );
                },
              ),
              primaryYAxis: const NumericAxis(isVisible: false, minimum: 0),
              plotAreaBorderWidth: 0,
              tooltipBehavior: TooltipBehavior(
                enable: true,
                color: AppTheme.deepInk,
                textStyle: const TextStyle(color: AppTheme.white, fontSize: 11),
                header: '',
                format: 'point.y',
              ),
              series: <CartesianSeries>[
                ColumnSeries<YearlyChartData, String>(
                  animationDuration: chartDuration,
                  dataSource: visibleData,
                  xValueMapper: (YearlyChartData d, _) => d.month,
                  yValueMapper: (YearlyChartData d, _) => d.income,
                  pointColorMapper:
                      (YearlyChartData d, _) =>
                          d.monthIndex == highlightedIndex
                              ? AppTheme.electricCobalt
                              : AppTheme.trackNeutral,
                  borderRadius: BorderRadius.circular(8),
                  spacing: 0.25,
                  width: 0.36,
                ),
                ColumnSeries<YearlyChartData, String>(
                  animationDuration: chartDuration,
                  dataSource: visibleData,
                  xValueMapper: (YearlyChartData d, _) => d.month,
                  yValueMapper: (YearlyChartData d, _) => d.expense,
                  pointColorMapper:
                      (YearlyChartData d, _) =>
                          d.monthIndex == highlightedIndex
                              ? AppTheme.deepInk
                              : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(8),
                  spacing: 0.25,
                  width: 0.36,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu Dark Ink (#141824) Sparkline Pertumbuhan Tabungan Bersih.
class CashFlowChart extends StatelessWidget {
  final List<YearlyChartData> data;

  const CashFlowChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    double cumulative = 0;
    final cashData =
        data.map((d) {
          cumulative += d.income - d.expense;
          return _CashFlowData(
            month: d.month,
            net: d.income - d.expense,
            cumulative: cumulative,
          );
        }).toList();

    final latestCumulative =
        cashData.isNotEmpty ? cashData.last.cumulative : 0.0;
    final totalIn = data.fold<double>(0, (s, d) => s + d.income);
    final savingRatio =
        totalIn > 0
            ? ((latestCumulative / totalIn) * 100).clamp(0, 100).round()
            : 0;
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final chartDuration = AppMotion.resolveChartAnimationMs(context);

    return DarkInkCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pertumbuhan Tabungan Bersih',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.electricCobalt,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '$savingRatio% Rasio',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.white,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              currency.format(latestCumulative),
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 26,
                color: AppTheme.white,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 132,
            child: SfCartesianChart(
              margin: EdgeInsets.zero,
              primaryXAxis: CategoryAxis(
                majorGridLines: const MajorGridLines(width: 0),
                axisLine: const AxisLine(width: 0),
                labelStyle: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
              ),
              primaryYAxis: const NumericAxis(isVisible: false),
              plotAreaBorderWidth: 0,
              series: <CartesianSeries<_CashFlowData, String>>[
                SplineAreaSeries<_CashFlowData, String>(
                  animationDuration: chartDuration,
                  dataSource: cashData,
                  xValueMapper: (d, _) => d.month,
                  yValueMapper: (d, _) => d.cumulative,
                  color: AppTheme.skyAccent,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppTheme.electricCobalt.withValues(alpha: 0.55),
                      AppTheme.electricCobalt.withValues(alpha: 0.0),
                    ],
                  ),
                  borderColor: AppTheme.skyAccent,
                  borderWidth: 2.8,
                  markerSettings: const MarkerSettings(isVisible: false),
                ),
                if (cashData.isNotEmpty)
                  ScatterSeries<_CashFlowData, String>(
                    animationDuration: chartDuration,
                    dataSource: [cashData.last],
                    xValueMapper: (d, _) => d.month,
                    yValueMapper: (d, _) => d.cumulative,
                    color: AppTheme.white,
                    markerSettings: const MarkerSettings(
                      isVisible: true,
                      color: AppTheme.white,
                      borderColor: AppTheme.electricCobalt,
                      borderWidth: 2.5,
                      width: 9,
                      height: 9,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Legenda berbentuk pill untuk kartu grafik.
class ChartLegendPill extends StatelessWidget {
  final Color color;
  final String label;

  const ChartLegendPill({super.key, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
