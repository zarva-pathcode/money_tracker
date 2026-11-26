import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/linear_regression.dart';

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

class _ForecastData {
  final String label;
  final double value;

  _ForecastData({required this.label, required this.value});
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

/// Grafik Dual Rounded Bar 6-12 bulan (bulan berjalan/aktif menyala #2563FF) + proyeksi.
class YearlyBarChart extends StatelessWidget {
  final List<YearlyChartData> data;

  const YearlyBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final window = data.length.clamp(1, 12);
    final recentStart = data.length >= 6 ? data.length - 6 : 0;
    final visibleData = data.sublist(recentStart);

    final netWindow = data.length >= 6 ? 6 : window;
    final netData = data.sublist(data.length - netWindow).map((d) {
      final net = d.income - d.expense;
      return d.income > 0 || d.expense > 0 ? net : 0.0;
    }).toList();
    final forecastVals = forecastMonths(netData, 3);
    final forecastLabels = ['F+1', 'F+2', 'F+3'];
    final hasData = netData.any((v) => v != 0);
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
              Wrap(
                spacing: 6,
                children: const [
                  ChartLegendPill(
                    color: AppTheme.electricCobalt,
                    label: 'Masuk',
                  ),
                  ChartLegendPill(
                    color: AppTheme.deepInk,
                    label: 'Keluar',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${totalSurplus >= 0 ? '+' : ''}${currency.format(totalSurplus)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 24,
              letterSpacing: -0.5,
              color: totalSurplus >= 0 ? AppTheme.deepInk : AppTheme.redDanger,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: SfCartesianChart(
              margin: EdgeInsets.zero,
              primaryXAxis: const CategoryAxis(
                majorGridLines: MajorGridLines(width: 0),
                axisLine: AxisLine(width: 0),
                labelStyle: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.mutedText,
                ),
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
                  dataSource: visibleData,
                  xValueMapper: (YearlyChartData d, _) => d.month,
                  yValueMapper: (YearlyChartData d, _) => d.income,
                  pointColorMapper: (YearlyChartData d, _) =>
                      d.monthIndex == activeMonth
                          ? AppTheme.electricCobalt
                          : AppTheme.trackNeutral,
                  borderRadius: BorderRadius.circular(7),
                  spacing: 0.25,
                  width: 0.36,
                ),
                ColumnSeries<YearlyChartData, String>(
                  dataSource: visibleData,
                  xValueMapper: (YearlyChartData d, _) => d.month,
                  yValueMapper: (YearlyChartData d, _) => d.expense,
                  pointColorMapper: (YearlyChartData d, _) =>
                      d.monthIndex == activeMonth
                          ? AppTheme.deepInk
                          : AppTheme.deepInk.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(7),
                  spacing: 0.25,
                  width: 0.36,
                ),
                if (hasData)
                  SplineSeries<_ForecastData, String>(
                    dataSource: List.generate(
                      3,
                      (i) => _ForecastData(
                        label: forecastLabels[i],
                        value: forecastVals[i].clamp(0, double.infinity),
                      ),
                    ),
                    xValueMapper: (_ForecastData d, _) => d.label,
                    yValueMapper: (_ForecastData d, _) => d.value,
                    color: AppTheme.skyAccent,
                    width: 2,
                    dashArray: const <double>[6, 3],
                    markerSettings: const MarkerSettings(
                      isVisible: true,
                      color: AppTheme.skyAccent,
                      width: 6,
                      height: 6,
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

/// Kartu Dark Ink (#141824) Sparkline Pertumbuhan Kas Kumulatif.
class CashFlowChart extends StatelessWidget {
  final List<YearlyChartData> data;

  const CashFlowChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    double cumulative = 0;
    final cashData = data.map((d) {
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
        totalIn > 0 ? ((latestCumulative / totalIn) * 100).clamp(0, 100).round() : 0;
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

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
                  'Pertumbuhan Kas Kumulatif',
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
          Text(
            currency.format(latestCumulative),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 26,
              color: AppTheme.white,
              fontFeatures: AppTheme.tabularFigures,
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
                  markerSettings: const MarkerSettings(
                    isVisible: true,
                    color: AppTheme.white,
                    borderColor: AppTheme.electricCobalt,
                    borderWidth: 2.5,
                    width: 8,
                    height: 8,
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
