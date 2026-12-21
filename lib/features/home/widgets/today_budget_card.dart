import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';

/// Kartu Jatah Hari Ini di Beranda (GlassCard + PacingProgressBar).
class TodayBudgetCard extends StatelessWidget {
  final VoidCallback? onManageBudgetTap;

  const TodayBudgetCard({super.key, this.onManageBudgetTap});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final budgetProvider = context.watch<BudgetProvider>();

    if (budgetProvider.budgets.isEmpty) {
      return const SizedBox.shrink();
    }

    final hideAmount = settings.hideAmount;
    final info = budgetProvider.getSmartDailyBudgetInfo(
      settings.periodStartDay,
    );

    final isExhausted =
        info.globalDailyAllowance <= 0 && info.globalSpentToday == 0;
    final isOver = info.globalRemainingToday < 0;
    final progress = isExhausted ? 1.0 : info.progress;
    final isWarning = !isOver && !isExhausted && progress > 0.85;

    final statusColor =
        isOver
            ? AppTheme.redDanger
            : (isExhausted || isWarning
                ? AppTheme.amberWarning
                : AppTheme.electricCobalt);
    final statusBg =
        isOver
            ? AppTheme.redTint
            : (isExhausted || isWarning
                ? AppTheme.amberTint
                : AppTheme.cobaltTint);

    final pctText = '${(progress * 100).clamp(0, 999).round()}%';
    final pillLabel = isOver ? 'Over' : (isExhausted ? 'Habis' : pctText);

    final dayFraction = DateTime.now().hour / 24.0;

    return TactilePress(
      enableHaptic: true,
      onTap: () => _showBreakdownBottomSheet(context, info, hideAmount),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 11),
        borderRadius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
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
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        pillLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child:
                    isExhausted
                        ? const Text(
                          'Batas periode tercapai',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.amberWarning,
                            letterSpacing: -0.3,
                          ),
                        )
                        : Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            RollingNumberText(
                              value:
                                  isOver
                                      ? info.globalRemainingToday.abs()
                                      : info.globalRemainingToday,
                              formatter:
                                  (v) =>
                                      isOver
                                          ? 'Lebih ${Formatters.formatRupiah(v)}'
                                          : Formatters.formatRupiah(v),
                              isMasked: hideAmount,
                              maskedText: isOver ? 'Lebih Rp •••' : 'Rp •••',
                              animateOnMount: true,
                              fitScaleDown: false,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color:
                                    isOver
                                        ? AppTheme.redDanger
                                        : AppTheme.deepInk,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const Text(
                              '  /  ',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.slateText,
                              ),
                            ),
                            RollingNumberText(
                              value: info.globalDailyAllowance,
                              formatter: (v) => Formatters.formatRupiah(v),
                              isMasked: hideAmount,
                              maskedText: 'Rp •••',
                              animateOnMount: true,
                              fitScaleDown: false,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.slateText,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
              ),
            ),
            const SizedBox(height: 6),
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
    bool hideAmount,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: AppGlassSheet.animationStyle(context),
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder:
          (sheetCtx) => _BreakdownBottomSheet(
            info: info,
            hideAmount: hideAmount,
            onManageBudgetTap:
                onManageBudgetTap == null
                    ? null
                    : () {
                      Navigator.pop(sheetCtx);
                      onManageBudgetTap!();
                    },
          ),
    );
  }
}

class _BreakdownBottomSheet extends StatelessWidget {
  final SmartDailyBudgetInfo info;
  final bool hideAmount;
  final VoidCallback? onManageBudgetTap;

  const _BreakdownBottomSheet({
    required this.info,
    required this.hideAmount,
    this.onManageBudgetTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExhausted =
        info.globalDailyAllowance <= 0 && info.globalSpentToday == 0;
    final isOver = info.globalRemainingToday < 0;
    final progress = isExhausted ? 1.0 : info.progress;
    final isWarning = !isOver && !isExhausted && progress > 0.85;
    final statusColor =
        isOver
            ? AppTheme.redDanger
            : (isExhausted || isWarning
                ? AppTheme.amberWarning
                : AppTheme.electricCobalt);
    final pctText = '${(progress * 100).clamp(0, 999).round()}%';
    final dayFraction = DateTime.now().hour / 24.0;

    String mask(double amount) =>
        hideAmount ? 'Rp •••' : Formatters.formatRupiah(amount);

    final overCategories = info.categories.where((c) => c.isDailyOver).toList();
    final normalCategories =
        info.categories.where((c) => !c.isDailyOver).toList()
          ..sort((a, b) => b.spentToday.compareTo(a.spentToday));

    return AppGlassSheet(
      maxHeightFraction: 0.82,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Jatah Hari Ini  ',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.deepInk,
                      ),
                    ),
                    TextSpan(
                      text: '· Sisa ${info.remainingDays} hr',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.slateText,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing:
                  onManageBudgetTap == null
                      ? null
                      : InkWell(
                        onTap: onManageBudgetTap,
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            'Atur',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.electricCobalt,
                            ),
                          ),
                        ),
                      ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  isExhausted
                      ? 'Batas periode habis'
                      : (isOver
                          ? 'Lebih ${mask(info.globalRemainingToday.abs())}'
                          : mask(info.globalRemainingToday)),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    color:
                        isOver
                            ? AppTheme.redDanger
                            : (isExhausted
                                ? AppTheme.amberWarning
                                : AppTheme.deepInk),
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isExhausted
                  ? 'Anggaran periode ini sudah terpakai penuh'
                  : (isOver
                      ? 'melebihi jatah ${mask(info.globalDailyAllowance)} hari ini'
                      : 'sisa aman dari ${mask(info.globalDailyAllowance)} hari ini'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppTheme.slateText,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PacingProgressBar(
                    progress: progress,
                    pacingProgress: dayFraction,
                    color: statusColor,
                    trackColor: AppTheme.deepInk.withValues(alpha: 0.12),
                    height: 8,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  isExhausted ? 'Habis' : pctText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
            if (info.categories.isEmpty) ...[
              const SizedBox(height: 20),
              AppGlassSheet.hairlineDivider(),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Belum ada kategori anggaran yang diatur',
                    style: TextStyle(fontSize: 13, color: AppTheme.slateText),
                  ),
                ),
              ),
            ] else ...[
              if (overCategories.isNotEmpty) ...[
                const SizedBox(height: 16),
                ...overCategories.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _OverCategoryStrip(
                      item: item,
                      hideAmount: hideAmount,
                    ),
                  ),
                ),
              ],
              if (normalCategories.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (int i = 0; i < normalCategories.length; i++) ...[
                  _OpenCategoryRow(
                    item: normalCategories[i],
                    hideAmount: hideAmount,
                  ),
                  if (i < normalCategories.length - 1)
                    AppGlassSheet.hairlineDivider(),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _OverCategoryStrip extends StatelessWidget {
  final CategoryAllowanceInfo item;
  final bool hideAmount;

  const _OverCategoryStrip({required this.item, required this.hideAmount});

  @override
  Widget build(BuildContext context) {
    String mask(double amount) =>
        hideAmount ? 'Rp •••' : Formatters.formatRupiah(amount);
    final overAmount = (item.spentToday - item.dailyPerDay).abs();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.redTint.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedAlert02,
                size: 18,
                color: AppTheme.redDanger,
                strokeWidth: 1.9,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.deepInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Keluar ${mask(item.spentToday)} · Jatah ${mask(item.dailyPerDay)}/hr',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF991B1B),
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 112),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                'Lebih ${mask(overAmount)}',
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.redDanger,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenCategoryRow extends StatelessWidget {
  final CategoryAllowanceInfo item;
  final bool hideAmount;

  const _OpenCategoryRow({required this.item, required this.hideAmount});

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(item.category);
    final isUntouched = item.spentToday <= 0;
    final progress = item.dailyProgress;
    final barColor =
        progress > 0.85 ? AppTheme.amberWarning : AppTheme.electricCobalt;
    final pct = '${(progress * 100).clamp(0, 999).round()}%';

    String mask(double amount) =>
        hideAmount ? 'Rp •••' : Formatters.formatRupiah(amount);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: HugeIcon(
                icon: style.hugeIcon,
                size: 18,
                color: AppTheme.deepInk,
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
                  item.category,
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
                  'Jatah ${mask(item.dailyPerDay)}/hr',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.slateText,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 124),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    mask(item.remainingTodayPerDay.clamp(0.0, double.infinity)),
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepInk,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                if (isUntouched)
                  const Text(
                    'Utuh',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emeraldPositive,
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 5,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: AppTheme.deepInk.withValues(
                              alpha: 0.10,
                            ),
                            valueColor: AlwaysStoppedAnimation(barColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        pct,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: barColor,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
