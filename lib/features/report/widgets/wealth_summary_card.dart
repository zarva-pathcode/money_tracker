import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Kartu ringkasan total kekayaan dengan Wealth Split Bar 2-segmen (Kas vs Tabungan).
class WealthSummaryCard extends StatelessWidget {
  final double allTimeBalance;
  final double totalGoals;

  const WealthSummaryCard({
    super.key,
    required this.allTimeBalance,
    required this.totalGoals,
  });

  @override
  Widget build(BuildContext context) {
    final totalWealth = allTimeBalance + totalGoals;
    final positiveCash = allTimeBalance > 0 ? allTimeBalance : 0.0;
    final positiveGoal = totalGoals > 0 ? totalGoals : 0.0;
    final sumPositive = positiveCash + positiveGoal;
    final cashPct =
        sumPositive > 0 ? ((positiveCash / sumPositive) * 100).round() : 0;
    final goalPct = sumPositive > 0 ? (100 - cashPct) : 0;

    final compactFormat = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: '',
      decimalDigits: 1,
    );
    final currencyFormat = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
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
              const Expanded(
                child: Text(
                  'Total Kekayaan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slateText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    currencyFormat.format(totalWealth),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepInk,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedSplitBar(
            height: 12,
            segments: [
              SplitSegment(
                value: positiveCash,
                color: AppTheme.deepInk,
                label: 'Kas',
              ),
              SplitSegment(
                value: positiveGoal,
                color: AppTheme.electricCobalt,
                label: 'Tabungan',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _LegendDot(
                color: AppTheme.deepInk,
                text: 'Kas $cashPct% (${compactFormat.format(allTimeBalance)})',
              ),
              const SizedBox(width: 16),
              _LegendDot(
                color: AppTheme.electricCobalt,
                text:
                    'Tabungan $goalPct% (${compactFormat.format(totalGoals)})',
                textColor: AppTheme.electricCobalt,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String text;
  final Color textColor;

  const _LegendDot({
    required this.color,
    required this.text,
    this.textColor = AppTheme.slateText,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: textColor,
                fontFeatures: AppTheme.tabularFigures,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ringkasan progres tabungan: net saving bulan ini + carousel goal.
class GoalsSummaryCard extends StatelessWidget {
  final List<PlanItem> plans;
  final double netSaving;

  const GoalsSummaryCard({
    super.key,
    required this.plans,
    required this.netSaving,
  });

  @override
  Widget build(BuildContext context) {
    if (plans.isEmpty) return const SizedBox.shrink();

    final compactFormat = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Progres Tabungan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.deepInk,
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          borderRadius: 20,
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color:
                      netSaving >= 0
                          ? AppTheme.emeraldTint
                          : AppTheme.amberTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: FaIcon(
                    netSaving >= 0
                        ? FontAwesomeIcons.piggyBank
                        : FontAwesomeIcons.arrowRight,
                    color:
                        netSaving >= 0
                            ? AppTheme.emeraldPositive
                            : AppTheme.amberWarning,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      netSaving >= 0
                          ? 'Tahun ini menabung'
                          : 'Tahun ini menarik tabungan',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Net: ${compactFormat.format(netSaving.abs())}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.deepInk,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      netSaving >= 0
                          ? AppTheme.emeraldPositive
                          : AppTheme.amberWarning,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${netSaving >= 0 ? '+' : ''}${compactFormat.format(netSaving)}',
                  style: const TextStyle(
                    color: AppTheme.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 112,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: plans.length,
            itemBuilder: (context, index) {
              final plan = plans[index];
              final color =
                  index == 0
                      ? AppTheme.electricCobalt
                      : AppTheme.chartPalette[index %
                          AppTheme.chartPalette.length];
              return GlassCard(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(14),
                borderRadius: 20,
                child: SizedBox(
                  width: 164,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          FaIcon(plan.icon, color: color, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              plan.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppTheme.deepInk,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        '${(plan.progressPercentage * 100).clamp(0, 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: color,
                          fontSize: 16,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            end: plan.progressPercentage.clamp(0.0, 1.0),
                          ),
                          duration: AppMotion.resolveDuration(
                            context,
                            AppMotion.slow,
                          ),
                          curve: AppMotion.smoothOut,
                          builder: (context, value, _) {
                            return LinearProgressIndicator(
                              value: value,
                              backgroundColor: AppTheme.trackNeutral,
                              color: color,
                              minHeight: 6,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
