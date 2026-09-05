import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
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

/// Grafik dual-bar arus kas per bulan + garis proyeksi 3 bulan (regresi linier).
class YearlyBarChart extends StatelessWidget {
  final List<YearlyChartData> data;

  const YearlyBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    // Gunakan 6-12 bulan terakhir untuk forecast
    final window = data.length.clamp(6, 12);
    final netData = data.sublist(data.length - window).map((d) {
      final net = d.income - d.expense;
      return d.income > 0 || d.expense > 0 ? net : 0.0;
    }).toList();
    final forecastVals = forecastMonths(netData, 3);
    final chartData = data.map((d) => YearlyChartData(
      month: d.month, income: d.income, expense: d.expense, monthIndex: d.monthIndex,
    )).toList();
    // Gabungkan forecast ke dalam list dengan label "Proyeksi"
    final forecastLabels = ['F+1', 'F+2', 'F+3'];
    final hasData = netData.any((v) => v != 0);

    return Container(
      height: 290,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Arus Kas per Bulan",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChartLegendPill(color: Colors.green[600]!, label: 'Pemasukan'),
              ChartLegendPill(color: Colors.red[500]!, label: 'Pengeluaran'),
              if (hasData) const ChartLegendPill(color: Colors.indigo, label: 'Proyeksi'),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SfCartesianChart(
              primaryXAxis: CategoryAxis(
                majorGridLines: const MajorGridLines(width: 0),
                axisLine: const AxisLine(width: 0),
                labelStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              primaryYAxis: NumericAxis(isVisible: false, minimum: 0),
              plotAreaBorderWidth: 0,
              tooltipBehavior: TooltipBehavior(
                enable: true,
                header: '',
                format: 'point.y',
              ),
              series: <CartesianSeries>[
                ColumnSeries<YearlyChartData, String>(
                  dataSource: chartData,
                  xValueMapper: (YearlyChartData d, _) => d.month,
                  yValueMapper: (YearlyChartData d, _) => d.income,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  color: Colors.green[500],
                  spacing: 0.25,
                  width: 0.35,
                ),
                ColumnSeries<YearlyChartData, String>(
                  dataSource: chartData,
                  xValueMapper: (YearlyChartData d, _) => d.month,
                  yValueMapper: (YearlyChartData d, _) => d.expense,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                  color: Colors.red[400],
                  spacing: 0.25,
                  width: 0.35,
                ),
                if (hasData)
                  SplineSeries<_ForecastData, String>(
                    dataSource: List.generate(3, (i) => _ForecastData(
                      label: forecastLabels[i],
                      value: forecastVals[i].clamp(0, double.infinity),
                    )),
                    xValueMapper: (_ForecastData d, _) => d.label,
                    yValueMapper: (_ForecastData d, _) => d.value,
                    color: Colors.indigo,
                    width: 2,
                    dashArray: [6, 3],
                    markerSettings: const MarkerSettings(
                      isVisible: true,
                      color: Colors.indigo,
                      width: 6,
                    ),
                    dataLabelSettings: const DataLabelSettings(
                      isVisible: true,
                      textStyle: TextStyle(fontSize: 9, color: Colors.indigo),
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

/// Grafik tren kas: net bulanan (bar) + kumulatif (spline area).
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

    final primary = Theme.of(context).primaryColor;
    return Container(
      height: 270,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tren Kas Kumulatif',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Pertumbuhan saldo bersih dari bulan ke bulan',
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChartLegendPill(color: Colors.teal[600]!, label: 'Net bulanan'),
              ChartLegendPill(color: primary, label: 'Kumulatif'),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SfCartesianChart(
              primaryXAxis: CategoryAxis(
                majorGridLines: const MajorGridLines(width: 0),
                axisLine: const AxisLine(width: 0),
                labelStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
              primaryYAxis: NumericAxis(isVisible: false),
              plotAreaBorderWidth: 0,
              series: <CartesianSeries<_CashFlowData, String>>[
                ColumnSeries<_CashFlowData, String>(
                  dataSource: cashData,
                  xValueMapper: (d, _) => d.month,
                  yValueMapper: (d, _) => d.net,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                  color: Colors.teal,
                  spacing: 0.35,
                  width: 0.45,
                  pointColorMapper: (d, _) => d.net >= 0 ? Colors.teal[400] : Colors.red[300],
                ),
                SplineAreaSeries<_CashFlowData, String>(
                  dataSource: cashData,
                  xValueMapper: (d, _) => d.month,
                  yValueMapper: (d, _) => d.cumulative,
                  color: primary,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      primary.withValues(alpha: 0.35),
                      primary.withValues(alpha: 0.03),
                    ],
                  ),
                  borderColor: primary,
                  borderWidth: 2.5,
                  markerSettings: MarkerSettings(
                    isVisible: true,
                    color: Colors.white,
                    borderColor: primary,
                    borderWidth: 2,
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
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
