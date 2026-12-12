import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/chart_data.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import '../widgets/expense_chart.dart';

/// Kartu donut distribusi bulanan + daftar top-4 kategori ber-mini bar.
class MonthlyDonutCard extends StatelessWidget {
  final bool isIncome;
  final double totalAmount;
  final List<ChartData> chartData;
  final String periodLabel;
  final String? topCategory;
  final double topCategoryAmount;
  final double topPercent;
  final NumberFormat currency;
  final VoidCallback? onTopCategoryTap;
  final VoidCallback? onToggleMode;

  const MonthlyDonutCard({
    super.key,
    required this.isIncome,
    required this.totalAmount,
    required this.chartData,
    required this.periodLabel,
    required this.topCategory,
    required this.topCategoryAmount,
    required this.topPercent,
    required this.currency,
    this.onTopCategoryTap,
    this.onToggleMode,
  });

  @override
  Widget build(BuildContext context) {
    final validItems =
        chartData
            .where((c) => c.category != 'Tidak ada data' && c.amount > 0)
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));
    final top4 = validItems.take(4).toList();
    final compact = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: '',
      decimalDigits: 0,
    );

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isIncome ? 'Kategori Pemasukan' : 'Kategori Pengeluaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (onToggleMode != null)
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      button: true,
                      label: 'Ganti mode kategori',
                      child: InkWell(
                        key: const Key('donut_mode_toggle'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onToggleMode!();
                        },
                        borderRadius: BorderRadius.circular(13),
                        child: AnimatedContainer(
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.fast,
                          ),
                          curve: AppMotion.standard,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isIncome
                                    ? AppTheme.emeraldPositive.withValues(
                                      alpha: 0.12,
                                    )
                                    : AppTheme.scaffoldBg,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color:
                                  isIncome
                                      ? AppTheme.emeraldPositive.withValues(
                                        alpha: 0.25,
                                      )
                                      : AppTheme.trackNeutral.withValues(
                                        alpha: 0.7,
                                      ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isIncome ? 'Pemasukan' : 'Pengeluaran',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      isIncome
                                          ? AppTheme.emeraldPositive
                                          : AppTheme.deepInk,
                                ),
                              ),
                              const SizedBox(width: 5),
                              HugeIcon(
                                icon:
                                    HugeIcons
                                        .strokeRoundedArrowDataTransferHorizontal,
                                size: 12.5,
                                strokeWidth: 1.9,
                                color:
                                    isIncome
                                        ? AppTheme.emeraldPositive
                                        : AppTheme.slateText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.scaffoldBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    '${validItems.length} kategori',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.slateText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FadeThroughSwitcher(
            duration: AppMotion.fast,
            alignment: Alignment.topCenter,
            child: Row(
              key: ValueKey('donut_body_${isIncome}_$periodLabel'),
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 132,
                  height: 132,
                  child: ExpenseChart(
                    totalAmount: totalAmount,
                    chartData: validItems.isEmpty ? chartData : validItems,
                    period: periodLabel,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child:
                      top4.isEmpty
                          ? const Text(
                            'Belum ada transaksi di periode ini',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.mutedText,
                            ),
                          )
                          : Column(
                            children: List.generate(top4.length, (idx) {
                              final item = top4[idx];
                              final pct =
                                  totalAmount > 0
                                      ? (item.amount / totalAmount).clamp(
                                        0.0,
                                        1.0,
                                      )
                                      : 0.0;
                              final barColor =
                                  AppTheme.chartPalette[idx %
                                      AppTheme.chartPalette.length];
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: idx == top4.length - 1 ? 0 : 10,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.category,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.deepInk,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          '${(pct * 100).round()}% · ${compact.format(item.amount)}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                idx == 0
                                                    ? AppTheme.electricCobalt
                                                    : AppTheme.slateText,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween<double>(end: pct),
                                        duration: AppMotion.resolveDuration(
                                          context,
                                          AppMotion.slow,
                                        ),
                                        curve: AppMotion.smoothOut,
                                        builder: (context, value, _) {
                                          return LinearProgressIndicator(
                                            value: value.clamp(0.0, 1.0),
                                            minHeight: 5,
                                            backgroundColor:
                                                AppTheme.trackNeutral,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  barColor,
                                                ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                ),
              ],
            ),
          ),
          if (topCategory case final String tc) ...[
            const SizedBox(height: 16),
            Material(
              color: AppTheme.cobaltTint,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTopCategoryTap,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Text(
                    onTopCategoryTap != null
                        ? 'Terbesar: $tc (${(topPercent * 100).round()}%) · Ketuk untuk rincian ›'
                        : 'Terbesar: $tc (${(topPercent * 100).round()}%) · ${currency.format(topCategoryAmount)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.electricCobalt,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
