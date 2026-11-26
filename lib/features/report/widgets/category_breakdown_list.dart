import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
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
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      borderRadius: 22,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.scaffoldBg,
                shape: BoxShape.circle,
              ),
              child: FaIcon(icon, size: 24, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(fontSize: 13, color: AppTheme.mutedText),
              textAlign: TextAlign.center,
            ),
          ],
        ),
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
              progressColor = AppTheme.redDanger;
            } else if (progress >= 0.8) {
              progressColor = AppTheme.amberWarning;
            } else {
              progressColor = AppTheme.emeraldPositive;
            }
          } else {
            progress = grandTotal == 0 ? 0 : spentAmount / grandTotal;
            label = currencyFormatter.format(spentAmount);
            progressColor = AppTheme.electricCobalt;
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
            child: GlassCard(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              borderRadius: 22,
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: FaIcon(icon, color: color, size: 17),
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
                                fontSize: 14,
                                color: AppTheme.deepInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              label,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.slateText,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.mutedText,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: AppTheme.trackNeutral,
                      color: budget != null ? progressColor : AppTheme.electricCobalt,
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      percentCaption,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.mutedText,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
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
