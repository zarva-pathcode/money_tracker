import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/features/transaction/screens/edit_expense_screen.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

/// Menampilkan bottom sheet detail transaksi bergaya Frosted Glass.
Future<void> showExpenseOptionsSheet(
  BuildContext context,
  Expense expense,
) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => ExpenseOptionsSheet(expense: expense),
  );
}

class ExpenseOptionsSheet extends StatelessWidget {
  final Expense expense;

  const ExpenseOptionsSheet({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final expenseProvider = context.read<ExpenseProvider>();
    final balances = context.read<AnalysisProvider>().getRunningBalances();
    final after = balances[expense.id] ?? 0.0;
    final before =
        after - (expense.type == 'income' ? expense.amount : -expense.amount);
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final dateString = DateFormat(
      'd MMM yyyy, HH:mm',
      'id_ID',
    ).format(expense.date);
    final style = Constants.getCategoryStyle(expense.category);
    final isIncome = expense.type == 'income';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
          decoration: BoxDecoration(
            color: AppTheme.scaffoldBg.withValues(alpha: 0.94),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: AppTheme.white, width: 1.2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppTheme.mutedText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isIncome ? AppTheme.emeraldTint : AppTheme.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.deepInk.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: FaIcon(
                        style.icon,
                        color: isIncome
                            ? AppTheme.emeraldPositive
                            : AppTheme.deepInk,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.title.isNotEmpty
                              ? expense.title
                              : expense.category,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.deepInk,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${expense.category} · $dateString',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                '${isIncome ? '+' : '−'}${currencyFormatter.format(expense.amount)}',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color:
                      isIncome ? AppTheme.emeraldPositive : AppTheme.deepInk,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              const SizedBox(height: 18),
              _BalanceImpactCard(
                before: before,
                after: after,
                currencyFormatter: currencyFormatter,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        navigator.pop();
                        navigator.push(
                          MaterialPageRoute(
                            builder: (_) => EditExpenseScreen(
                              expense: expense,
                              onSave: (updatedExpense) =>
                                  expenseProvider.editExpense(
                                updatedExpense,
                                sttCategory: expense.category,
                              ),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text('Edit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.deepInk,
                        foregroundColor: AppTheme.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () => _confirmDelete(
                        context,
                        navigator,
                        messenger,
                        expenseProvider,
                      ),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.redDanger,
                        size: 18,
                      ),
                      label: const Text(
                        'Hapus',
                        style: TextStyle(
                          color: AppTheme.redDanger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppTheme.redTint,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    NavigatorState navigator,
    ScaffoldMessengerState messenger,
    ExpenseProvider expenseProvider,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Data ini akan dihapus permanen dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              expenseProvider.deleteExpense(expense.id);
              Navigator.pop(ctx);
              navigator.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Transaksi berhasil dihapus')),
              );
            },
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppTheme.redDanger),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceImpactCard extends StatelessWidget {
  final double before;
  final double after;
  final NumberFormat currencyFormatter;

  const _BalanceImpactCard({
    required this.before,
    required this.after,
    required this.currencyFormatter,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      borderRadius: 20,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo Sebelum',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  currencyFormatter.format(before),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slateText,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 38,
            color: AppTheme.trackNeutral,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Saldo Sesudah',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currencyFormatter.format(after),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color:
                          after >= 0 ? AppTheme.deepInk : AppTheme.redDanger,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
