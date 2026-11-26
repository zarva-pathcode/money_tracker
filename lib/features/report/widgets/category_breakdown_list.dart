import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/utils/constants.dart';
import '../widgets/category_detail_bottom_sheet.dart';

/// Kartu empty state saat kategori periode ini masih kosong.
class EmptyCategoryCard extends StatelessWidget {
  final String message;
  final FaIconData icon;

  const EmptyCategoryCard({
    super.key,
    required this.message,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: FaIcon(icon, size: 24, color: Colors.grey[400]),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Rincian kategori pengeluaran: kartu progres + budget + drill-down sheet.
class ExpenseCategoryBreakdown extends StatelessWidget {
  final Map<String, double> totals;
  final List<Expense> transactions;
  final double grandTotal;
  final List<BudgetItem> budgets;
  final String periodLabel;

  const ExpenseCategoryBreakdown({
    super.key,
    required this.totals,
    required this.transactions,
    required this.grandTotal,
    required this.budgets,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (totals.isEmpty) {
      return const EmptyCategoryCard(
        message: 'Belum ada pengeluaran bulan ini',
        icon: FontAwesomeIcons.basketShopping,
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
          final spentAmount = entry.value;

          // Cari apakah ada budget untuk kategori ini
          BudgetItem? budget;
          try {
            budget = budgets.whereType<BudgetItem>().firstWhere(
              (b) => b.category == categoryName,
            );
          } catch (_) {
            budget = null;
          }

          double progress;
          String label;
          Color progressColor;

          if (budget != null) {
            progress = spentAmount / budget.limitAmount;
            label =
                "${currencyFormatter.format(spentAmount)} / ${currencyFormatter.format(budget.limitAmount)}";

            if (progress >= 1.0) {
              progress = 1.0;
              progressColor = Colors.red;
            } else if (progress >= 0.8) {
              progressColor = Colors.orange;
            } else {
              progressColor = Colors.green;
            }
          } else {
            progress = grandTotal == 0 ? 0 : spentAmount / grandTotal;
            label = currencyFormatter.format(spentAmount);
            progressColor = Theme.of(context).primaryColor;
          }

          final style = Constants.getCategoryStyle(categoryName);
          final color = style.color;
          final icon = style.icon;

          // Transaksi dalam kategori ini
          final catTransactions = transactions
              .where((e) => e.category == categoryName && e.type == 'expense')
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));

          final percentCaption =
              budget != null
                  ? '${(progress * 100).toStringAsFixed(0)}% dari anggaran'
                  : '${(progress * 100).toStringAsFixed(1)}% dari total pengeluaran';

          return GestureDetector(
            key: ValueKey(categoryName),
            onTap: () {
              // Drill-down: tampilkan seluruh transaksi kategori ini
              // dalam bottom sheet detail.
              CategoryDetailBottomSheet.show(
                context,
                categoryName: categoryName,
                transactions: catTransactions,
                type: 'expense',
                periodLabel: periodLabel,
                categoryTotal: spentAmount,
                grandTotal: grandTotal,
                budgetLimit: budget?.limitAmount,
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
                              label,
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
                      value: progress,
                      backgroundColor: Colors.grey[100],
                      color: budget != null ? progressColor : color,
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      percentCaption,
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
