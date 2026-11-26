import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Kartu progres anggaran kategori + badge status.
class CategoryDetailBudgetCard extends StatelessWidget {
  final double spent;
  final double limit;
  final NumberFormat currency;

  const CategoryDetailBudgetCard({
    super.key,
    required this.spent,
    required this.limit,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (spent / limit).clamp(0.0, 1.0);
    final remaining = limit - spent;
    final String status;
    final Color statusColor;
    final Color statusBg;
    if (progress >= 1.0) {
      status = 'Over Budget';
      statusColor = Colors.red.shade700;
      statusBg = Colors.red.shade50;
    } else if (progress >= 0.8) {
      status = 'Waspada';
      statusColor = Colors.orange.shade800;
      statusBg = Colors.orange.shade50;
    } else {
      status = 'Aman';
      statusColor = Colors.green.shade700;
      statusBg = Colors.green.shade50;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Anggaran kategori',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[600],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[100],
              color: statusColor,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            remaining >= 0
                ? 'Terpakai ${currency.format(spent)} dari ${currency.format(limit)} \u2022 Sisa ${currency.format(remaining)}'
                : 'Terpakai ${currency.format(spent)} dari ${currency.format(limit)} \u2022 Lebih ${currency.format(-remaining)}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
