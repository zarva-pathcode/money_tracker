import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import '../widgets/category_breakdown_list.dart';
import '../widgets/category_detail_bottom_sheet.dart';

/// Rincian kategori pemasukan: 1 kartu kaca terpadu + Subtle Depth Bar + drill-down sheet.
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
        hugeIcon: HugeIcons.strokeRoundedMoney03,
      );
    }

    double sanitize(double value) =>
        (value.isNaN || value.isInfinite || value < 0) ? 0.0 : value;

    final safeGrandTotal = sanitize(grandTotal);
    final sortedEntries =
        totals.entries.toList()
          ..sort((a, b) => sanitize(b.value).compareTo(sanitize(a.value)));

    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return GlassCard(
      padding: const EdgeInsets.all(8),
      borderRadius: 24,
      child: Column(
        children: [
          for (int idx = 0; idx < sortedEntries.length; idx++) ...[
            Builder(
              builder: (context) {
                final entry = sortedEntries[idx];
                final categoryName = entry.key;
                final amount = sanitize(entry.value);
                final rawRatio =
                    safeGrandTotal > 0 ? (amount / safeGrandTotal) : 0.0;
                final style = Constants.getCategoryStyle(categoryName);

                final catTransactions =
                    transactions
                        .where(
                          (e) =>
                              e.category == categoryName && e.type == 'income',
                        )
                        .toList()
                      ..sort((a, b) => b.date.compareTo(a.date));

                return CategoryDepthRow(
                  rowKey: ValueKey(categoryName),
                  categoryName: categoryName,
                  subtitle: '${catTransactions.length} transaksi',
                  amountText: currencyFormatter.format(amount),
                  percentText: '${(rawRatio * 100).round()}%',
                  progress: rawRatio,
                  hugeIcon: style.hugeIcon,
                  iconColor: AppTheme.emeraldPositive,
                  depthColor:
                      idx == 0
                          ? AppTheme.emeraldPositive.withValues(alpha: 0.09)
                          : AppTheme.deepInk.withValues(alpha: 0.05),
                  subtitleColor: AppTheme.mutedText,
                  subtitleWeight: FontWeight.w500,
                  percentColor:
                      idx == 0 ? AppTheme.emeraldPositive : AppTheme.mutedText,
                  percentWeight: idx == 0 ? FontWeight.w600 : FontWeight.w500,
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
                      grandTotal: safeGrandTotal,
                    );
                  },
                );
              },
            ),
            if (idx < sortedEntries.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
