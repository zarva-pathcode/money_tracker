import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import '../widgets/category_detail_bottom_sheet.dart';

/// Format nominal rupiah menjadi bentuk ringkas (mis. `Rp 1jt`, `Rp 500rb`).
String formatCompactRupiah(double value) {
  if (value.isNaN || value.isInfinite || value <= 0) {
    return 'Rp 0';
  }
  String trimDecimal(double n) {
    final s = n.toStringAsFixed(1);
    return (s.endsWith('.0') ? s.substring(0, s.length - 2) : s).replaceAll(
      '.',
      ',',
    );
  }

  if (value >= 1e9) return 'Rp ${trimDecimal(value / 1e9)}M';
  if (value >= 1e6) return 'Rp ${trimDecimal(value / 1e6)}jt';
  if (value >= 1e3) return 'Rp ${trimDecimal(value / 1e3)}rb';
  return 'Rp ${value.round()}';
}

/// Kartu empty state saat kategori periode ini masih kosong.
class EmptyCategoryCard extends StatelessWidget {
  final String message;
  final List<List<dynamic>> hugeIcon;

  const EmptyCategoryCard({
    super.key,
    required this.message,
    required this.hugeIcon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      borderRadius: 24,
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
              child: HugeIcon(
                icon: hugeIcon,
                size: 24,
                strokeWidth: 1.7,
                color: AppTheme.mutedText,
              ),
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

/// Baris rincian kategori bergaya Subtle Depth Bar (Monokrom 60-30-10).
class CategoryDepthRow extends StatelessWidget {
  final Key? rowKey;
  final String categoryName;
  final String subtitle;
  final String amountText;
  final String percentText;
  final double progress;
  final List<List<dynamic>> hugeIcon;
  final Color iconColor;
  final Color depthColor;
  final Color subtitleColor;
  final FontWeight subtitleWeight;
  final Color percentColor;
  final FontWeight percentWeight;
  final VoidCallback onTap;

  const CategoryDepthRow({
    super.key,
    this.rowKey,
    required this.categoryName,
    required this.subtitle,
    required this.amountText,
    required this.percentText,
    required this.progress,
    required this.hugeIcon,
    required this.iconColor,
    required this.depthColor,
    required this.subtitleColor,
    required this.subtitleWeight,
    required this.percentColor,
    required this.percentWeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safeProgress =
        (progress.isNaN || progress.isInfinite)
            ? 0.0
            : progress.clamp(0.0, 1.0);

    return Material(
      key: rowKey,
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth =
                constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
            final minWidth = math.min(maxWidth, 56.0);
            final fillWidth = math.min(
              maxWidth,
              math.max(minWidth, maxWidth * safeProgress),
            );

            return Stack(
              children: [
                if (safeProgress > 0 && maxWidth > 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: fillWidth,
                    child: DecoratedBox(
                      key: const ValueKey('category_depth_fill'),
                      decoration: BoxDecoration(
                        color: depthColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.deepInk.withValues(alpha: 0.06),
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: HugeIcon(
                            icon: hugeIcon,
                            color: iconColor,
                            size: 17,
                            strokeWidth: 1.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              categoryName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppTheme.deepInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: subtitleWeight,
                                color: subtitleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 140),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                amountText,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.deepInk,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            percentText,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: percentWeight,
                              color: percentColor,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Rincian kategori pengeluaran: 1 kartu kaca terpadu + Subtle Depth Bar + drill-down sheet.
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
        hugeIcon: HugeIcons.strokeRoundedShoppingBag01,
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
                final spentAmount = sanitize(entry.value);

                BudgetItem? budget;
                for (final b in budgets) {
                  if (b.category == categoryName &&
                      b.limitAmount.isFinite &&
                      b.limitAmount > 0) {
                    budget = b;
                    break;
                  }
                }

                final style = Constants.getCategoryStyle(categoryName);
                final catTransactions =
                    transactions
                        .where(
                          (e) =>
                              e.category == categoryName && e.type == 'expense',
                        )
                        .toList()
                      ..sort((a, b) => b.date.compareTo(a.date));

                final double rawRatio;
                final String subtitle;
                final Color depthColor;
                final Color subtitleColor;
                final FontWeight subtitleWeight;
                final Color percentColor;
                final FontWeight percentWeight;

                if (budget != null) {
                  rawRatio = spentAmount / budget.limitAmount;
                  final isOver = spentAmount > budget.limitAmount;
                  subtitle =
                      isOver
                          ? 'Over +${formatCompactRupiah(spentAmount - budget.limitAmount)}'
                          : 'Batas ${formatCompactRupiah(budget.limitAmount)}';
                  depthColor =
                      isOver
                          ? AppTheme.redDanger.withValues(alpha: 0.085)
                          : (idx == 0
                              ? AppTheme.electricCobalt.withValues(alpha: 0.08)
                              : AppTheme.deepInk.withValues(alpha: 0.055));
                  subtitleColor =
                      isOver ? AppTheme.redDanger : AppTheme.mutedText;
                  subtitleWeight = isOver ? FontWeight.w600 : FontWeight.w500;
                  percentColor =
                      isOver
                          ? AppTheme.redDanger
                          : (idx == 0
                              ? AppTheme.electricCobalt
                              : AppTheme.slateText);
                  percentWeight = isOver ? FontWeight.w700 : FontWeight.w600;
                } else {
                  rawRatio =
                      safeGrandTotal > 0 ? (spentAmount / safeGrandTotal) : 0.0;
                  subtitle = '${catTransactions.length} transaksi';
                  depthColor =
                      idx == 0
                          ? AppTheme.electricCobalt.withValues(alpha: 0.08)
                          : AppTheme.deepInk.withValues(alpha: 0.05);
                  subtitleColor = AppTheme.mutedText;
                  subtitleWeight = FontWeight.w500;
                  percentColor =
                      idx == 0 ? AppTheme.electricCobalt : AppTheme.mutedText;
                  percentWeight = idx == 0 ? FontWeight.w600 : FontWeight.w500;
                }

                final percentText = '${(rawRatio * 100).round()}%';

                return CategoryDepthRow(
                  rowKey: ValueKey(categoryName),
                  categoryName: categoryName,
                  subtitle: subtitle,
                  amountText: currencyFormatter.format(spentAmount),
                  percentText: percentText,
                  progress: rawRatio,
                  hugeIcon: style.hugeIcon,
                  iconColor: AppTheme.deepInk,
                  depthColor: depthColor,
                  subtitleColor: subtitleColor,
                  subtitleWeight: subtitleWeight,
                  percentColor: percentColor,
                  percentWeight: percentWeight,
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
                      grandTotal: safeGrandTotal,
                      budgetLimit: budget?.limitAmount,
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
