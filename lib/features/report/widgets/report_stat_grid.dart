import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/utils/constants.dart';

/// Grid 2x2 statistik tahunan: rata-rata pengeluaran/pemasukan,
/// bulan paling boros, dan surplus rata-rata.
class ReportStatGrid extends StatelessWidget {
  final double avgExpense;
  final double avgIncome;
  final int? highestMonth;
  final double highestValue;

  const ReportStatGrid({
    super.key,
    required this.avgExpense,
    required this.avgIncome,
    required this.highestMonth,
    required this.highestValue,
  });

  @override
  Widget build(BuildContext context) {
    final surplus = avgIncome - avgExpense;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard("Rata-rata Pengeluaran", avgExpense, Icons.show_chart_rounded, Colors.orange),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard("Rata-rata Pemasukan", avgIncome, Icons.trending_up_rounded, Colors.green),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                "Paling Boros",
                highestValue,
                Icons.warning_amber_rounded,
                Colors.red,
                subtitle: highestMonth != null ? Constants.months[highestMonth! - 1] : "-",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                "Surplus Rata-rata",
                surplus > 0 ? surplus : 0,
                Icons.savings_rounded,
                surplus > 0 ? Colors.teal : Colors.grey,
                subtitle: surplus > 0 ? "Positif" : (surplus < 0 ? "Defisit" : "Imbang"),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final double value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  const _StatCard(
    this.title,
    this.value,
    this.icon,
    this.color, {
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 1,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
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
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
          const SizedBox(height: 4),
          Text(
            currencyFormat.format(value),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: Colors.black87,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
