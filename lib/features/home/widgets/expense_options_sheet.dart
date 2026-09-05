import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/features/transaction/screens/edit_expense_screen.dart';
import 'package:money_tracker/utils/constants.dart';

/// Menampilkan bottom sheet opsi transaksi:
/// detail + kartu dampak saldo (Sebelum ➔ Sesudah) + tombol Edit/Hapus.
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
    // Ambil state object di awal agar callback tetap valid setelah sheet di-pop.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final expenseProvider = context.read<ExpenseProvider>();
    final balances =
        context.read<AnalysisProvider>().getRunningBalances();
    final after = balances[expense.id] ?? 0.0;
    final before =
        after - (expense.type == 'income' ? expense.amount : -expense.amount);
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    // Formatter Tanggal Lengkap (Hari, Tgl Bulan Tahun • Jam)
    final dateString = DateFormat(
      'EEEE, d MMMM yyyy • HH:mm',
      'id_ID',
    ).format(expense.date);

    final style = Constants.getCategoryStyle(expense.category);
    final color = style.color;
    final icon = style.icon;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // 2. Header: ikon besar + judul + badge waktu + nominal
          Row(
            children: [
              // Ikon Kategori
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: FaIcon(icon, color: color, size: 26),
                ),
              ),
              const SizedBox(width: 16),

              // Info Teks
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Judul / Kategori
                    Text(
                      expense.title.isNotEmpty
                          ? expense.title
                          : expense.category,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 6),

                    // Badge waktu
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        dateString,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Nominal besar dengan tanda +/− sesuai tipe
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${expense.type == 'income' ? '+' : '−'} ${currencyFormatter.format(expense.amount)}',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color:
                    expense.type == 'income'
                        ? Colors.green[700]
                        : Colors.red[700],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // 3. Kartu dampak ke saldo (Sebelum ➔ Sesudah)
          _BalanceImpactCard(
            before: before,
            after: after,
            currencyFormatter: currencyFormatter,
          ),

          const SizedBox(height: 20),

          // 4. Tombol aksi berdampingan: Edit + Hapus
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute(
                        builder:
                            (_) => EditExpenseScreen(
                              expense: expense,
                              onSave:
                                  (updatedExpense) => expenseProvider
                                      .editExpense(
                                        updatedExpense,
                                        sttCategory: expense.category,
                                      ),
                            ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text("Edit"),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextButton.icon(
                  onPressed: () {
                    _confirmDelete(
                      context,
                      navigator,
                      messenger,
                      expenseProvider,
                    );
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red[600],
                    size: 18,
                  ),
                  label: Text(
                    "Hapus",
                    style: TextStyle(
                      color: Colors.red[600],
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: Colors.red[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Dialog konfirmasi hapus terpisah.
  void _confirmDelete(
    BuildContext context,
    NavigatorState navigator,
    ScaffoldMessengerState messenger,
    ExpenseProvider expenseProvider,
  ) {
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Hapus Transaksi?"),
            content: const Text(
              "Data ini akan dihapus permanen dan tidak bisa dikembalikan.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Batal"),
              ),
              TextButton(
                onPressed: () {
                  expenseProvider.deleteExpense(expense.id);
                  Navigator.pop(ctx);
                  navigator.pop();
                  messenger.showSnackBar(
                    const SnackBar(content: Text("Transaksi berhasil dihapus")),
                  );
                },
                child: const Text("Hapus", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }
}

/// Kartu ringkasan dampak transaksi ke saldo (Sebelum ➔ Sesudah).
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
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dampak ke Saldo',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[500],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sebelum',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currencyFormatter.format(before),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).primaryColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Sesudah',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currencyFormatter.format(after),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: after >= 0
                            ? Theme.of(context).primaryColor
                            : Colors.red[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
