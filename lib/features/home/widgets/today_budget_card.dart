import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';

/// Kartu Jatah Hari Ini di Beranda (GlassCard + PacingProgressBar).
class TodayBudgetCard extends StatelessWidget {
  const TodayBudgetCard({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final budgetProvider = context.watch<BudgetProvider>();

    if (budgetProvider.budgets.isEmpty) {
      return const SizedBox.shrink();
    }

    final info = budgetProvider.getSmartDailyBudgetInfo(
      settings.periodStartDay,
    );

    final isOver = info.globalRemainingToday < 0;
    final progress = info.progress;
    final isWarning = !isOver && progress > 0.85;

    final statusColor = isOver
        ? AppTheme.redDanger
        : (isWarning ? AppTheme.amberWarning : AppTheme.electricCobalt);
    final statusBg = isOver
        ? AppTheme.redTint
        : (isWarning ? AppTheme.amberTint : AppTheme.cobaltTint);

    final pctText = '${(progress * 100).clamp(0, 999).round()}%';
    final dayFraction = DateTime.now().hour / 24.0;

    return AnimatedTap(
      onTap: () => _showBreakdownBottomSheet(context, info),
      child: GlassCard(
        padding: const EdgeInsets.all(18),
        borderRadius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Jatah Hari Ini · Sisa ${info.remainingDays} hr',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.slateText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isOver
                        ? 'Over ${Formatters.formatRupiah(info.globalRemainingToday.abs())}'
                        : pctText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  Formatters.formatRupiah(info.globalSpentToday),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepInk,
                    letterSpacing: -0.4,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                Text(
                  ' / ${Formatters.formatRupiah(info.globalDailyAllowance)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PacingProgressBar(
              progress: progress,
              pacingProgress: dayFraction,
              color: statusColor,
              height: 8,
            ),
          ],
        ),
      ),
    );
  }

  void _showBreakdownBottomSheet(
    BuildContext context,
    SmartDailyBudgetInfo info,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BreakdownBottomSheet(info: info),
    );
  }
}

class _BreakdownBottomSheet extends StatelessWidget {
  final SmartDailyBudgetInfo info;

  const _BreakdownBottomSheet({required this.info});

  @override
  Widget build(BuildContext context) {
    final isOver = info.globalRemainingToday < 0;
    final statusColor =
        isOver ? AppTheme.redDanger : AppTheme.electricCobalt;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.scaffoldBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppTheme.mutedText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    const Text(
                      'Rincian Jatah Harian',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.deepInk,
                      ),
                    ).animate().fadeIn(duration: 280.ms),
                    const SizedBox(height: 4),
                    Text(
                      'Rollover otomatis · ${info.remainingDays} hari tersisa di periode ini',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SummaryCard(info: info, statusColor: statusColor),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Jatah per Kategori',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.deepInk,
                          ),
                        ),
                        Text(
                          '${info.categories.length} kategori',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (info.categories.isEmpty)
                      const GlassCard(
                        child: Center(
                          child: Text(
                            'Belum ada kategori anggaran yang diatur',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.mutedText,
                            ),
                          ),
                        ),
                      )
                    else
                      ...info.categories.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CategoryTile(item: item),
                        ),
                      ),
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

class _SummaryCard extends StatelessWidget {
  final SmartDailyBudgetInfo info;
  final Color statusColor;

  const _SummaryCard({required this.info, required this.statusColor});

  @override
  Widget build(BuildContext context) {
    final isOver = info.globalRemainingToday < 0;
    return DarkInkCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: _summaryItem(
              label: 'Terpakai',
              value: Formatters.formatRupiah(info.globalSpentToday),
            ),
          ),
          Container(
            width: 1,
            height: 36,
            color: Colors.white.withValues(alpha: 0.16),
          ),
          Expanded(
            child: _summaryItem(
              label: 'Jatah',
              value: Formatters.formatRupiah(info.globalDailyAllowance),
            ),
          ),
          Container(
            width: 1,
            height: 36,
            color: Colors.white.withValues(alpha: 0.16),
          ),
          Expanded(
            child: _summaryItem(
              label: isOver ? 'Lebih' : 'Sisa',
              value: Formatters.formatRupiah(
                info.globalRemainingToday.abs(),
              ),
              valueColor: isOver ? const Color(0xFFFCA5A5) : AppTheme.skyAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem({
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppTheme.white,
            fontFeatures: AppTheme.tabularFigures,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryAllowanceInfo item;

  const _CategoryTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final isCatOver = item.isOver;
    final style = Constants.getCategoryStyle(item.category);
    final accent = isCatOver ? AppTheme.redDanger : AppTheme.electricCobalt;

    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isCatOver ? AppTheme.redTint : AppTheme.cobaltTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: FaIcon(style.icon, size: 16, color: accent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.category,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepInk,
                      ),
                    ),
                    Text(
                      'Jatah: ${Formatters.formatRupiah(item.dailyAllowance)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.mutedText,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                Formatters.formatRupiah(item.spentToday),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: isCatOver ? AppTheme.redDanger : AppTheme.deepInk,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          PacingProgressBar(
            progress: item.progress,
            color: accent,
            height: 6,
          ),
        ],
      ),
    );
  }
}
