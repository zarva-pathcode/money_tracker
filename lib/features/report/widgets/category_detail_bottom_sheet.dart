import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

/// Bottom sheet drill-down kategori laporan bergaya Floating Frosted Glass (Sheet 14).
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
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder:
          (context) => CategoryDetailBottomSheet(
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
    final dateFormat = DateFormat('d MMM, HH:mm', 'id_ID');

    final count = transactions.length;
    final average = count > 0 ? categoryTotal / count : 0.0;
    final biggest = transactions.fold<double>(
      0,
      (max, e) => e.amount > max ? e.amount : max,
    );
    final sharePct =
        grandTotal > 0 ? ((categoryTotal / grandTotal) * 100).round() : 0;
    final bl = budgetLimit;
    final hasBudget = bl != null && bl > 0;
    final budgetProgress =
        hasBudget ? (categoryTotal / bl).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = hasBudget && categoryTotal > bl;

    return AppGlassSheet(
      maxHeightFraction: 0.84,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppGlassSheet.headerRow(
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: HugeIcon(
                      icon: style.hugeIcon,
                      color: AppTheme.deepInk,
                      size: 17,
                      strokeWidth: 1.8,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.deepInk,
                        ),
                      ),
                      Text(
                        periodLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.cobaltTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$sharePct%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.electricCobalt,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                currency.format(categoryTotal),
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: AppTheme.deepInk,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
          if (hasBudget) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: budgetProgress.clamp(0.0, 1.0)),
                duration: AppMotion.resolveDuration(context, AppMotion.slow),
                curve: AppMotion.smoothOut,
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 7,
                    backgroundColor: AppTheme.deepInk.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation(
                      isOverBudget
                          ? AppTheme.redDanger
                          : AppTheme.electricCobalt,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${(categoryTotal / bl * 100).round()}% dari batas ${currency.format(bl)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isOverBudget ? AppTheme.redDanger : AppTheme.slateText,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            '$count transaksi · Rata-rata ${compact.format(average)} · Terbesar ${compact.format(biggest)}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.slateText,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 14),
          AppGlassSheet.hairlineDivider(),
          const SizedBox(height: 12),
          const Text(
            'Riwayat Kategori',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.slateText,
            ),
          ),
          const SizedBox(height: 6),
          if (count == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: Text(
                  'Belum ada transaksi di kategori ini',
                  style: TextStyle(fontSize: 13, color: AppTheme.slateText),
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: transactions.length,
                separatorBuilder: (_, __) => AppGlassSheet.hairlineDivider(),
                itemBuilder: (context, index) {
                  final tx = transactions[index];
                  final title = tx.title.isNotEmpty ? tx.title : tx.category;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.deepInk,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                dateFormat.format(tx.date),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.slateText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 128),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${isExpense ? '-' : '+'}${currency.format(tx.amount)}',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color:
                                    isExpense
                                        ? AppTheme.deepInk
                                        : AppTheme.emeraldPositive,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
