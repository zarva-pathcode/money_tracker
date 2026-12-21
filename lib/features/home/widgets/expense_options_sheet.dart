import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/features/transaction/screens/edit_expense_screen.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';

/// Menampilkan bottom sheet detail transaksi bergaya Floating Frosted Glass.
Future<void> showExpenseOptionsSheet(BuildContext context, Expense expense) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    isScrollControlled: true,
    useSafeArea: true,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder: (_) => ExpenseOptionsSheet(expense: expense),
  );
}

class ExpenseOptionsSheet extends StatefulWidget {
  final Expense expense;

  const ExpenseOptionsSheet({super.key, required this.expense});

  @override
  State<ExpenseOptionsSheet> createState() => _ExpenseOptionsSheetState();
}

class _ExpenseOptionsSheetState extends State<ExpenseOptionsSheet> {
  bool _isDeleting = false;
  bool _isDeleteDialogOpen = false;
  final String _deleteIdempotencyKey = const Uuid().v4();

  @override
  Widget build(BuildContext context) {
    final expense = widget.expense;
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
    final dateString = DateFormat('d MMM, HH:mm', 'id_ID').format(expense.date);
    final style = Constants.getCategoryStyle(expense.category);
    final isIncome = expense.type == 'income';

    return AppGlassSheet(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color:
                          isIncome
                              ? AppTheme.emeraldTint
                              : Colors.white.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: HugeIcon(
                        icon: style.hugeIcon,
                        color:
                            isIncome
                                ? AppTheme.emeraldPositive
                                : AppTheme.deepInk,
                        size: 18,
                        strokeWidth: 1.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.title.isNotEmpty
                              ? expense.title
                              : expense.category,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.deepInk,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${expense.category} · $dateString',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.slateText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              trailing: InkWell(
                onTap:
                    _isDeleting
                        ? null
                        : () => _confirmDelete(
                          context,
                          navigator,
                          messenger,
                          expenseProvider,
                        ),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.redDanger,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${isIncome ? '+' : '-'}${currencyFormatter.format(expense.amount)}',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    color:
                        isIncome ? AppTheme.emeraldPositive : AppTheme.deepInk,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _BalanceImpactStrip(
              before: before,
              after: after,
              currencyFormatter: currencyFormatter,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  navigator.pop();
                  navigator.push(
                    MaterialPageRoute(
                      builder:
                          (_) => EditExpenseScreen(
                            expense: expense,
                            onSave:
                                (updatedExpense, allocations, idempotencyKey) =>
                                    expenseProvider
                                        .updateExpenseWithAllocations(
                                          original: expense,
                                          updated: updatedExpense,
                                          allocations: allocations,
                                          sttCategory: expense.category,
                                          idempotencyKey: idempotencyKey,
                                        ),
                          ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.deepInk,
                  foregroundColor: AppTheme.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Edit Transaksi',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    NavigatorState navigator,
    ScaffoldMessengerState messenger,
    ExpenseProvider expenseProvider,
  ) async {
    if (_isDeleting || _isDeleteDialogOpen) return;
    _isDeleteDialogOpen = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Hapus Transaksi?'),
            content: const Text(
              'Data ini akan dihapus permanen dan tidak bisa dikembalikan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  'Hapus',
                  style: TextStyle(color: AppTheme.redDanger),
                ),
              ),
            ],
          ),
    );
    _isDeleteDialogOpen = false;
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    var completed = false;
    try {
      await expenseProvider.deleteExpense(
        widget.expense.id,
        idempotencyKey: _deleteIdempotencyKey,
      );
      completed = true;
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil dihapus')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(mapTransactionError(error))),
      );
    } finally {
      if (!completed && mounted) setState(() => _isDeleting = false);
    }
  }
}

class _BalanceImpactStrip extends StatelessWidget {
  final double before;
  final double after;
  final NumberFormat currencyFormatter;

  const _BalanceImpactStrip({
    required this.before,
    required this.after,
    required this.currencyFormatter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo sebelum',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.slateText,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    currencyFormatter.format(before),
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slateText,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: AppTheme.slateText,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Saldo sesudah',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.slateText,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    currencyFormatter.format(after),
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepInk,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
