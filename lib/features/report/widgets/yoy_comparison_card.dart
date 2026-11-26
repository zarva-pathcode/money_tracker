import 'package:flutter/material.dart';

/// Kartu pertumbuhan tahunan (YoY): badge tren pengeluaran vs pemasukan.
///
/// Warna mengikuti makna: naik = buruk untuk pengeluaran, baik untuk pemasukan.
class YoyComparisonCard extends StatelessWidget {
  final double expenseChange;
  final double incomeChange;
  final int compareYear;

  const YoyComparisonCard({
    super.key,
    required this.expenseChange,
    required this.incomeChange,
    required this.compareYear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pertumbuhan Tahunan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'vs $compareYear',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ChangeBadge(
                  'Pengeluaran',
                  expenseChange,
                  // Naik = buruk untuk pengeluaran
                  invertMeaning: true,
                ),
              ),
              Container(width: 1, height: 52, color: Colors.grey[200]),
              Expanded(
                child: _ChangeBadge(
                  'Pemasukan',
                  incomeChange,
                  // Naik = baik untuk pemasukan
                  invertMeaning: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Badge tren YoY: warna mengikuti makna (naik belum tentu baik).
class _ChangeBadge extends StatelessWidget {
  final String label;
  final double change;
  final bool invertMeaning;

  const _ChangeBadge(
    this.label,
    this.change, {
    required this.invertMeaning,
  });

  @override
  Widget build(BuildContext context) {
    final isUp = change > 0;
    final isDown = change < 0;
    // Untuk pengeluaran: naik = merah (buruk). Untuk pemasukan sebaliknya.
    final isGood = invertMeaning ? isDown : isUp;
    final isBad = invertMeaning ? isUp : isDown;
    final trendColor =
        isGood
            ? Colors.green.shade700
            : (isBad ? Colors.red.shade700 : Colors.grey.shade500);
    final trendBg =
        isGood
            ? Colors.green.shade50
            : (isBad ? Colors.red.shade50 : Colors.grey.shade100);
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: trendBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isUp
                    ? Icons.trending_up_rounded
                    : (isDown
                        ? Icons.trending_down_rounded
                        : Icons.remove_rounded),
                size: 16,
                color: trendColor,
              ),
              const SizedBox(width: 4),
              Text(
                '${change.abs().toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: trendColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
