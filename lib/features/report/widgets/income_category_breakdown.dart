import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/utils/constants.dart';
import '../widgets/category_breakdown_list.dart';
import '../widgets/category_detail_bottom_sheet.dart';

/// Rincian kategori pemasukan: kartu progres + drill-down sheet.
class IncomeCategoryBreakdown extends StatelessWidget {
  final Map<String, double> totals;
  final List<Expense> transactions;
  final double grandTotal;
  final String periodLabel;

  const IncomeCategoryBreakdown({
    super.key,
    required this.totals,
    required this.transactions,
    required this.grandTotal,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (totals.isEmpty) {
      return const EmptyCategoryCard(
        message: 'Belum ada pemasukan bulan ini',
        icon: FontAwesomeIcons.wallet,
      );
    }

    final sortedEntries =
        totals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    final currencyFormatter = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        ...sortedEntries.map((entry) {
          final categoryName = entry.key;
          final amount = entry.value;
          final percent = grandTotal > 0 ? amount / grandTotal : 0.0;

          final style = Constants.getCategoryStyle(categoryName);
          final color = style.color;
          final icon = style.icon;

          final catTransactions = transactions
              .where((e) => e.category == categoryName && e.type == 'income')
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));

          return GestureDetector(
            key: ValueKey(categoryName),
            onTap: () {
              // Drill-down: tampilkan seluruh transaksi kategori ini
              // dalam bottom sheet detail.
              CategoryDetailBottomSheet.show(
                context,
                categoryName: categoryName,
                transactions: catTransactions,
                type: 'income',
                periodLabel: periodLabel,
                categoryTotal: amount,
                grandTotal: grandTotal,
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade100),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Center(
                          child: FaIcon(icon, color: color, size: 19),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              categoryName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              currencyFormatter.format(amount),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.grey[400],
                        size: 22,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: percent,
                      backgroundColor: Colors.grey[100],
                      color: color,
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${(percent * 100).toStringAsFixed(1)}% dari total pemasukan',
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
