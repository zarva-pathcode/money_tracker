import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'expense_options_sheet.dart';

/// Daftar transaksi Home yang dikelompokkan per hari (kartu kaca + ikon monokrom).
class TransactionListView extends StatelessWidget {
  final List<Expense> expenses;

  const TransactionListView({super.key, required this.expenses});

  static Map<String, List<Expense>> groupByDay(List<Expense> expenses) {
    final grouped = <String, List<Expense>>{};
    for (var expense in expenses) {
      final dateKey = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      ).toString();
      grouped.putIfAbsent(dateKey, () => []).add(expense);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.white.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.white),
                ),
                child: const FaIcon(
                  FontAwesomeIcons.fileInvoiceDollar,
                  size: 36,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Belum ada transaksi',
                style: TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final groupedExpenses = groupByDay(expenses);
    final sortedKeys = groupedExpenses.keys.toList()
      ..sort((a, b) => DateTime.parse(b).compareTo(DateTime.parse(a)));

    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, keyboardVisible ? 20 : 116),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final dateKey = sortedKeys[index];
          final dayExpenses = groupedExpenses[dateKey] ?? const <Expense>[];
          final date = DateTime.parse(dateKey);
          final dailyIncome = dayExpenses
              .where((e) => e.type == 'income')
              .fold(0.0, (sum, e) => sum + e.amount);
          final dailyExpense = dayExpenses
              .where((e) => e.type == 'expense')
              .fold(0.0, (sum, e) => sum + e.amount);

          final runningBalances =
              context.read<AnalysisProvider>().getRunningBalances();
          final hideAmount = context.read<SettingsProvider>().hideAmount;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('d MMM · EEEE', 'id_ID').format(date),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepInk,
                      ),
                    ),
                    Row(
                      children: [
                        if (dailyIncome > 0)
                          _DailyBadge(
                            text:
                                '+${NumberFormat.compactCurrency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0).format(dailyIncome)}',
                            color: AppTheme.emeraldPositive,
                            bg: AppTheme.emeraldTint,
                          ),
                        if (dailyExpense > 0)
                          _DailyBadge(
                            text:
                                '-${NumberFormat.compactCurrency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0).format(dailyExpense)}',
                            color: AppTheme.slateText,
                            bg: Colors.white.withValues(alpha: 0.78),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              ...dayExpenses.map((expense) {
                final after = runningBalances[expense.id] ?? 0.0;
                return TransactionCard(
                  expense: expense,
                  runningBalance: after,
                  hideAmount: hideAmount,
                  onTap: () => showExpenseOptionsSheet(context, expense),
                );
              }),
            ],
          );
        }, childCount: sortedKeys.length),
      ),
    );
  }
}

class _DailyBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;

  const _DailyBadge({
    required this.text,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
    );
  }
}

/// Kartu individual transaksi dengan ikon monokrom #141824 (atau emerald untuk income).
class TransactionCard extends StatelessWidget {
  final Expense expense;
  final double runningBalance;
  final bool hideAmount;
  final VoidCallback onTap;

  const TransactionCard({
    super.key,
    required this.expense,
    required this.runningBalance,
    required this.hideAmount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(expense.category);
    final isIncome = expense.type == 'income';

    return AnimatedTap(
      onTap: onTap,
      child: GlassCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        borderRadius: 20,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isIncome ? AppTheme.emeraldTint : AppTheme.scaffoldBg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: FaIcon(
                  style.icon,
                  color: isIncome ? AppTheme.emeraldPositive : AppTheme.deepInk,
                  size: 16,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title.isNotEmpty
                        ? expense.title
                        : expense.category,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepInk,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    expense.title.isNotEmpty
                        ? '${expense.category} · ${DateFormat('HH:mm').format(expense.date)}'
                        : DateFormat('HH:mm').format(expense.date),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncome ? '+' : '-'}${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(expense.amount)}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color:
                        isIncome ? AppTheme.emeraldPositive : AppTheme.deepInk,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hideAmount
                      ? 'Rp •••'
                      : NumberFormat.compactCurrency(
                          locale: 'id_ID',
                          symbol: 'Saldo ',
                          decimalDigits: 0,
                        ).format(runningBalance),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: runningBalance >= 0
                        ? AppTheme.mutedText
                        : AppTheme.redDanger,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
