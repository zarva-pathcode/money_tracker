import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import '../screens/monthly_report_detail_screen.dart';
import 'package:money_tracker/utils/constants.dart';

/// Daftar kartu riwayat bulanan setahun: out/in + pill Surplus/Defisit +
/// indikator tren vs bulan lalu. Tap membuka [MonthlyReportDetailScreen].
class MonthlyCashflowList extends StatelessWidget {
  final Map<int, double> monthlyExpenses;
  final Map<int, double> monthlyIncomes;
  final List<Expense> allExpenses;
  final int year;

  const MonthlyCashflowList({
    super.key,
    required this.monthlyExpenses,
    required this.monthlyIncomes,
    required this.allExpenses,
    required this.year,
  });

  @override
  Widget build(BuildContext context) {
    final currentMonth = year < DateTime.now().year ? 12 : DateTime.now().month;
    final activeMonths =
        monthlyExpenses.keys.where((m) => m <= currentMonth).toList();
    activeMonths.sort((a, b) => b.compareTo(a));

    final compactFormat = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Riwayat Bulanan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.deepInk,
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: activeMonths.length,
          itemBuilder: (context, index) {
            final month = activeMonths[index];
            final expense = monthlyExpenses[month]!;
            final income = monthlyIncomes[month] ?? 0;
            final saving = income - expense;

            double? prevExpense;
            if (month > 1) prevExpense = monthlyExpenses[month - 1];

            bool isHigher = false;
            bool isSaving = false;
            if (prevExpense != null && prevExpense > 0) {
              isHigher = expense > prevExpense;
              isSaving = expense < prevExpense;
            }

            final isSurplusMonth = saving >= 0;
            final statusColor =
                isSurplusMonth ? AppTheme.emeraldPositive : AppTheme.redDanger;
            final statusBg =
                isSurplusMonth ? AppTheme.emeraldTint : AppTheme.redTint;
            return GlassCard(
              margin: const EdgeInsets.only(bottom: 12),
              padding: EdgeInsets.zero,
              borderRadius: 22,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  final monthExpenses =
                      allExpenses
                          .where(
                            (e) => e.date.month == month && e.date.year == year,
                          )
                          .toList();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) => MonthlyReportDetailScreen(
                            month: month,
                            year: year,
                            expenses: monthExpenses,
                            periodStart: DateTime(year, month, 1),
                          ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: AppTheme.cobaltTint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              Constants.months[month - 1]
                                  .substring(0, 3)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.electricCobalt,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Out: ${compactFormat.format(expense)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                          color: AppTheme.deepInk,
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'In: ${compactFormat.format(income)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                          color: AppTheme.emeraldPositive,
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: statusBg,
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isSurplusMonth
                                                  ? Icons.savings_rounded
                                                  : Icons.warning_rounded,
                                              size: 11,
                                              color: statusColor,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                isSurplusMonth
                                                    ? 'Surplus ${compactFormat.format(saving)}'
                                                    : 'Defisit ${compactFormat.format(saving.abs())}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: statusColor,
                                                  fontWeight: FontWeight.w700,
                                                  fontFeatures:
                                                      AppTheme.tabularFigures,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (month > 1) ...[
                                      const SizedBox(width: 8),
                                      Icon(
                                        isHigher
                                            ? Icons.trending_up_rounded
                                            : (isSaving
                                                ? Icons.trending_down_rounded
                                                : Icons.remove_rounded),
                                        size: 14,
                                        color:
                                            isHigher
                                                ? AppTheme.redDanger
                                                : (isSaving
                                                    ? AppTheme.emeraldPositive
                                                    : AppTheme.mutedText),
                                      ),
                                    ],
                                  ],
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
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
