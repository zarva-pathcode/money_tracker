import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/chart_data.dart';
import '../widgets/cash_flow_hero.dart';
import '../widgets/expense_chart.dart';

/// Kartu donut distribusi bulanan + highlight kategori terbesar.
class MonthlyDonutCard extends StatelessWidget {
  final bool isIncome;
  final double totalAmount;
  final List<ChartData> chartData;
  final String periodLabel;
  final String? topCategory;
  final double topCategoryAmount;
  final double topPercent;
  final NumberFormat currency;

  const MonthlyDonutCard({
    super.key,
    required this.isIncome,
    required this.totalAmount,
    required this.chartData,
    required this.periodLabel,
    required this.topCategory,
    required this.topCategoryAmount,
    required this.topPercent,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isIncome ? "Distribusi Pemasukan" : "Distribusi Pengeluaran",
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 260,
            child: ExpenseChart(
              totalAmount: totalAmount,
              chartData: chartData,
              period: periodLabel,
            ),
          ),
          if (topCategory != null) ...[
            const SizedBox(height: 16),
            TopCategoryPill(
              categoryName: topCategory!,
              amount: topCategoryAmount,
              percent: topPercent,
              currency: currency,
            ),
          ],
        ],
      ),
    );
  }
}
