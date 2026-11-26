import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/report/widgets/category_detail_budget_card.dart';
import 'package:money_tracker/features/report/widgets/category_detail_empty_state.dart';
import 'package:money_tracker/features/report/widgets/category_detail_hero_card.dart';
import 'package:money_tracker/features/report/widgets/category_detail_stat_card.dart';
import 'package:money_tracker/features/report/widgets/category_detail_transaction_tile.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/utils/constants.dart';

/// Bottom sheet drill-down: menampilkan seluruh transaksi dalam satu
/// kategori pada periode terpilih, beserta ringkasan statistiknya.
class CategoryDetailBottomSheet extends StatelessWidget {
  final String categoryName;
  final List<Expense> transactions;
  final String type;
  final String periodLabel;
  final double categoryTotal;
  final double grandTotal;
  final double? budgetLimit;

  const CategoryDetailBottomSheet({
    super.key,
    required this.categoryName,
    required this.transactions,
    required this.type,
    required this.periodLabel,
    required this.categoryTotal,
    required this.grandTotal,
    this.budgetLimit,
  });

  /// Menampilkan sheet dari halaman laporan.
  static Future<void> show(
    BuildContext context, {
    required String categoryName,
    required List<Expense> transactions,
    required String type,
    required String periodLabel,
    required double categoryTotal,
    required double grandTotal,
    double? budgetLimit,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CategoryDetailBottomSheet(
        categoryName: categoryName,
        transactions: transactions,
        type: type,
        periodLabel: periodLabel,
        categoryTotal: categoryTotal,
        grandTotal: grandTotal,
        budgetLimit: budgetLimit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(categoryName);
    final color = style.color;
    final icon = style.icon;
    final isExpense = type == 'expense';

    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final compact = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final dateFormat = DateFormat('dd MMM yyyy \u2022 HH:mm', 'id_ID');

    final count = transactions.length;
    final average = count > 0 ? categoryTotal / count : 0.0;
    final biggest = transactions.fold<double>(
      0,
      (max, e) => e.amount > max ? e.amount : max,
    );
    final percent = grandTotal > 0 ? categoryTotal / grandTotal : 0.0;
    final amountColor = isExpense ? Colors.red.shade700 : Colors.green.shade700;
    final bl = budgetLimit;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF7F8FA),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    CategoryDetailHeroCard(
                      categoryName: categoryName,
                      periodLabel: periodLabel,
                      categoryTotal: categoryTotal,
                      percent: percent,
                      color: color,
                      icon: icon,
                      currency: currency,
                    )
                        .animate()
                        .fadeIn(duration: 350.ms, curve: Curves.easeOut)
                        .slideY(
                          begin: 0.15,
                          end: 0,
                          duration: 350.ms,
                          curve: Curves.easeOutQuad,
                        ),
                    if (bl != null && bl > 0) ...[
                      const SizedBox(height: 12),
                      CategoryDetailBudgetCard(
                        spent: categoryTotal,
                        limit: bl,
                        currency: currency,
                      )
                          .animate()
                          .fadeIn(
                            delay: 80.ms,
                            duration: 350.ms,
                            curve: Curves.easeOut,
                          )
                          .slideY(
                            begin: 0.15,
                            end: 0,
                            delay: 80.ms,
                            duration: 350.ms,
                            curve: Curves.easeOutQuad,
                          ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CategoryDetailStatCard(
                          icon: FontAwesomeIcons.receipt,
                          label: 'Transaksi',
                          value: '$count',
                          color: color,
                        ),
                        const SizedBox(width: 10),
                        CategoryDetailStatCard(
                          icon: FontAwesomeIcons.chartColumn,
                          label: 'Rata-rata',
                          value: compact.format(average),
                          color: color,
                        ),
                        const SizedBox(width: 10),
                        CategoryDetailStatCard(
                          icon: FontAwesomeIcons.trophy,
                          label: 'Terbesar',
                          value: compact.format(biggest),
                          color: color,
                        ),
                      ],
                    )
                        .animate()
                        .fadeIn(
                          delay: 160.ms,
                          duration: 350.ms,
                          curve: Curves.easeOut,
                        )
                        .slideY(
                          begin: 0.15,
                          end: 0,
                          delay: 160.ms,
                          duration: 350.ms,
                          curve: Curves.easeOutQuad,
                        ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Semua transaksi',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$count item',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (count == 0)
                      CategoryDetailEmptyState(color: color)
                    else
                      ...transactions.asMap().entries.map((entry) {
                        final tx = entry.value;
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: entry.key == transactions.length - 1
                                ? 0
                                : 10,
                          ),
                          child: CategoryDetailTransactionTile(
                            tx: tx,
                            color: color,
                            amountColor: amountColor,
                            amountText:
                                '${isExpense ? '-' : '+'} ${currency.format(tx.amount)}',
                            dateText: dateFormat.format(tx.date),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
