import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'expense_options_sheet.dart';

/// Daftar transaksi Home yang dikelompokkan per hari (gaya kartu harian).
///
/// Mengembalikan sliver agar bisa dipasang langsung di dalam
/// [CustomScrollView] Home. Tap pada kartu membuka [showExpenseOptionsSheet].
class TransactionListView extends StatelessWidget {
  final List<Expense> expenses;

  const TransactionListView({super.key, required this.expenses});

  /// Kelompokkan transaksi berdasarkan tanggal (tanpa jam).
  static Map<String, List<Expense>> groupByDay(List<Expense> expenses) {
    final grouped = <String, List<Expense>>{};
    for (var expense in expenses) {
      final dateKey =
          DateTime(
            expense.date.year,
            expense.date.month,
            expense.date.day,
          ).toString();
      if (!grouped.containsKey(dateKey)) {
        grouped[dateKey] = [];
      }
      grouped[dateKey]!.add(expense);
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
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: FaIcon(
                  FontAwesomeIcons.fileInvoiceDollar,
                  size: 40,
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Belum ada transaksi',
                style: TextStyle(
                  color: Colors.grey[800],
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // 1. Grouping Data
    final groupedExpenses = groupByDay(expenses);

    final sortedKeys =
        groupedExpenses.keys.toList()
          ..sort((a, b) => DateTime.parse(b).compareTo(DateTime.parse(a)));

    // 2. Build UI List
    // Padding bawah 100 agar item terakhir tidak tertutup navbar/FAB.
    // Saat keyboard terbuka navbar/FAB disembunyikan (main_screen),
    // jadi padding dikecilkan agar tidak ada ruang kosong besar.
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(20, 10, 20, keyboardVisible ? 20 : 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final dateKey = sortedKeys[index];
          final dayExpenses = groupedExpenses[dateKey]!;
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
              // A. HEADER TANGGAL (Transparan & Minimalis)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Tanggal
                    Row(
                      children: [
                        Text(
                          "${date.day}",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat(
                                'EEEE',
                                'id_ID',
                              ).format(date).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Text(
                              DateFormat('MMMM yyyy', 'id_ID').format(date),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Ringkasan Harian (Income & Expense)
                    Row(
                      children: [
                        if (dailyIncome > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: Colors.green[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green[100]!),
                            ),
                            child: Text(
                              '+${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(dailyIncome)}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700],
                              ),
                            ),
                          ),
                        if (dailyExpense > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            margin: const EdgeInsets.only(left: 8),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red[100]!),
                            ),
                            child: Text(
                              '-${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(dailyExpense)}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.red[700],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // B. LIST ITEM (Individual Cards)
              ...dayExpenses.map((expense) {
                final after = runningBalances[expense.id] ?? 0.0;
                return TransactionCard(
                  expense: expense,
                  runningBalance: after,
                  hideAmount: hideAmount,
                  onTap:
                      () => showExpenseOptionsSheet(context, expense),
                );
              }),
            ],
          );
        }, childCount: sortedKeys.length),
      ),
    );
  }
}

/// Kartu individual satu transaksi (gaya Monthly Report).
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
    final color = style.color;
    final icon = style.icon;

    return Container(
      margin: const EdgeInsets.only(bottom: 12), // Jarak antar kartu
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20), // Radius membulat
        border: Border.all(color: Colors.grey[100]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AnimatedTap(
          onTap: onTap, // Buka menu opsi
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // 1. Ikon Kategori (Kotak Rounded)
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(child: FaIcon(icon, color: color, size: 20)),
                ),

                const SizedBox(width: 16),

                // 2. Info Teks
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
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Tampilkan Kategori jika ada judul, atau Jam jika tidak ada judul
                      Text(
                        expense.title.isNotEmpty
                            ? "${expense.category} • ${DateFormat('HH:mm').format(expense.date)}"
                            : DateFormat('HH:mm').format(expense.date),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Nominal + Running Balance
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      hideAmount
                          ? 'Rp •••••'
                          : NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(runningBalance),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: runningBalance >= 0
                            ? Colors.grey[500]
                            : Colors.red[400],
                      ),
                    ),
                    if (!hideAmount)
                      Icon(
                        Icons.arrow_upward,
                        size: 10,
                        color: runningBalance >= 0
                            ? Colors.grey[400]
                            : Colors.red[300],
                      ),
                    if (!hideAmount) const SizedBox(height: 1),
                    Text(
                      (expense.type == 'income' ? '+ ' : '- ') +
                          NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp ',
                            decimalDigits: 0,
                          ).format(expense.amount),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color:
                            expense.type == 'income'
                                ? Colors.green[700]
                                : Colors.red[700],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
