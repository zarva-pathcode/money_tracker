import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'expense_options_sheet.dart';

/// Daftar transaksi Home yang dikelompokkan per hari (kartu kaca + ikon monokrom).
class TransactionListView extends StatelessWidget {
  final List<Expense> expenses;
  final String filterSignature;
  final bool isActive;

  const TransactionListView({
    super.key,
    required this.expenses,
    this.filterSignature = '',
    this.isActive = true,
  });

  static Map<String, List<Expense>> groupByDay(List<Expense> expenses) {
    final grouped = <String, List<Expense>>{};
    for (var expense in expenses) {
      final dateKey =
          DateTime(
            expense.date.year,
            expense.date.month,
            expense.date.day,
          ).toString();
      grouped.putIfAbsent(dateKey, () => []).add(expense);
    }
    return grouped;
  }

  static String _formatDayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    final shortDate = DateFormat('d MMM', 'id_ID').format(date);
    if (diff == 0) return 'Hari Ini · $shortDate';
    if (diff == 1) return 'Kemarin · $shortDate';
    return DateFormat('d MMM · EEEE', 'id_ID').format(date);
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
                child: const HugeIcon(
                  icon: HugeIcons.strokeRoundedInvoice01,
                  size: 34,
                  color: AppTheme.mutedText,
                  strokeWidth: 1.7,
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
    final sortedKeys =
        groupedExpenses.keys.toList()
          ..sort((a, b) => DateTime.parse(b).compareTo(DateTime.parse(a)));

    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, keyboardVisible ? 20 : 116),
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

          // Hitung offset urutan item sebelum grup ini untuk stagger capped.
          var itemOffset = 0;
          for (var i = 0; i < index; i++) {
            itemOffset += 1 + (groupedExpenses[sortedKeys[i]]?.length ?? 0);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StaggeredEntrance(
                key: ValueKey('tx_hdr_${filterSignature}_$dateKey'),
                index: itemOffset,
                active: isActive,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(2, index == 0 ? 16 : 14, 2, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _formatDayLabel(date),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.deepInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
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
              ),
              for (var i = 0; i < dayExpenses.length; i++)
                StaggeredEntrance(
                  key: ValueKey(
                    'tx_item_${filterSignature}_${dayExpenses[i].id}',
                  ),
                  index: itemOffset + 1 + i,
                  active: isActive,
                  child: TransactionCard(
                    expense: dayExpenses[i],
                    runningBalance: runningBalances[dayExpenses[i].id] ?? 0.0,
                    hideAmount: hideAmount,
                    onTap: () => showExpenseOptionsSheet(context, dayExpenses[i]),
                  ),
                ),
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

    return TactilePress(
      onTap: onTap,
      pressedScale: TactilePress.cardScale,
      enableHaptic: true,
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
                child: HugeIcon(
                  icon: style.hugeIcon,
                  color: isIncome ? AppTheme.emeraldPositive : AppTheme.deepInk,
                  size: 19,
                  strokeWidth: 1.8,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title.isNotEmpty ? expense.title : expense.category,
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 136),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${isIncome ? '+' : '-'}${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(expense.amount)}',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color:
                            isIncome
                                ? AppTheme.emeraldPositive
                                : AppTheme.deepInk,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      hideAmount
                          ? 'Rp •••'
                          : NumberFormat.compactCurrency(
                            locale: 'id_ID',
                            symbol: 'Saldo ',
                            decimalDigits: 0,
                          ).format(runningBalance),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color:
                            runningBalance >= 0
                                ? AppTheme.mutedText
                                : AppTheme.redDanger,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
