import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/period_helper.dart';

/// Hero Home bergaya Clean Open Glass (60-30-10 Electric Cobalt):
/// Mode switcher kaca, tombol sembunyikan saldo, nominal utama tnum,
/// 2 pil arus kas operasional, dan 4 Glass Quick Action Squircles.
class HomeHeroCard extends StatelessWidget {
  final bool showKekayaanMode;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback? onVoiceTap;
  final VoidCallback? onScanTap;
  final VoidCallback? onSavingsTap;
  final VoidCallback? onRecurringTap;

  const HomeHeroCard({
    super.key,
    required this.showKekayaanMode,
    required this.onModeChanged,
    this.onVoiceTap,
    this.onScanTap,
    this.onSavingsTap,
    this.onRecurringTap,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer4<
      ExpenseProvider,
      AnalysisProvider,
      PlanProvider,
      SettingsProvider
    >(
      builder: (context, provider, analysisProvider, planProvider, settings, _) {
        final showKekayaan = showKekayaanMode;
        final hideAmount = settings.hideAmount;
        final payDay = settings.periodStartDay;

        final flowIncome = analysisProvider.getPeriodIncome(payDay);
        final flowExpenses = analysisProvider.getPeriodExpenses(payDay);
        final flowBalance = flowIncome - flowExpenses;

        final allTimeBal = analysisProvider.allTimeBalance;
        final totalGoals = planProvider.plans.fold<double>(
          0,
          (sum, p) => sum + p.currentAmount,
        );
        final totalWealth = allTimeBal + totalGoals;

        final currencyFormat = NumberFormat.currency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );
        final compactFormat = NumberFormat.compactCurrency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );

        final heroLabel = showKekayaan
            ? 'Total Kekayaan'
            : (payDay > 1
                ? 'Tersedia (${PeriodHelper.formatPeriodRange(payDay)})'
                : 'Tersedia Periode Ini');

        final displayAmount = hideAmount
            ? 'Rp •••••'
            : currencyFormat.format(showKekayaan ? totalWealth : allTimeBal);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode Switcher Kaca + Eye Toggle
            Row(
              children: [
                Container(
                  width: 244,
                  height: 42,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.56),
                    borderRadius: BorderRadius.circular(21),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Row(
                    children: [
                      _HeroModeItem(
                        selected: !showKekayaan,
                        label: 'Uang Saya',
                        onTap: () => onModeChanged(false),
                      ),
                      _HeroModeItem(
                        selected: showKekayaan,
                        label: 'Total Kekayaan',
                        onTap: () => onModeChanged(true),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => settings.setHideAmount(!hideAmount),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.72),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.white),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.deepInk.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: FaIcon(
                        hideAmount
                            ? FontAwesomeIcons.eyeSlash
                            : FontAwesomeIcons.eye,
                        color: AppTheme.deepInk,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Label & Nominal Hero
            Text(
              heroLabel,
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                displayAmount,
                style: const TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2 Pil Kaca Arus Kas Operasional
            Row(
              children: showKekayaan
                  ? [
                      _FlowPill(
                        dotColor: flowBalance >= 0
                            ? AppTheme.emeraldPositive
                            : AppTheme.redDanger,
                        label: 'Arus Kas',
                        value: hideAmount
                            ? 'Rp •••'
                            : compactFormat.format(flowBalance),
                      ),
                      const SizedBox(width: 10),
                      _FlowPill(
                        dotColor: AppTheme.electricCobalt,
                        label: 'Ditabung',
                        value: hideAmount
                            ? 'Rp •••'
                            : compactFormat.format(totalGoals),
                      ),
                    ]
                  : [
                      _FlowPill(
                        dotColor: AppTheme.emeraldPositive,
                        label: 'Masuk',
                        value: hideAmount
                            ? 'Rp •••'
                            : '+${compactFormat.format(flowIncome)}',
                      ),
                      const SizedBox(width: 10),
                      _FlowPill(
                        dotColor: AppTheme.deepInk,
                        label: 'Keluar',
                        value: hideAmount
                            ? 'Rp •••'
                            : '-${compactFormat.format(flowExpenses)}',
                      ),
                    ],
            ),

            // 4 Glass Quick Action Squircles
            if (onVoiceTap != null ||
                onScanTap != null ||
                onSavingsTap != null ||
                onRecurringTap != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  _QuickActionSquircle(
                    icon: FontAwesomeIcons.microphone,
                    label: 'Suara',
                    onTap: onVoiceTap,
                  ),
                  const SizedBox(width: 10),
                  _QuickActionSquircle(
                    icon: FontAwesomeIcons.expand,
                    label: 'Scan',
                    onTap: onScanTap,
                  ),
                  const SizedBox(width: 10),
                  _QuickActionSquircle(
                    icon: FontAwesomeIcons.wallet,
                    label: 'Tabung',
                    onTap: onSavingsTap,
                  ),
                  const SizedBox(width: 10),
                  _QuickActionSquircle(
                    icon: FontAwesomeIcons.repeat,
                    label: 'Rutin',
                    onTap: onRecurringTap,
                  ),
                ],
              ),
            ],
          ],
        )
            .animate()
            .fadeIn(duration: 360.ms, curve: Curves.easeOut)
            .slideY(
              begin: 0.06,
              end: 0,
              duration: 360.ms,
              curve: Curves.easeOutQuad,
            );
      },
    );
  }
}

class _HeroModeItem extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;

  const _HeroModeItem({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: selected ? AppTheme.white : Colors.transparent,
            borderRadius: BorderRadius.circular(17),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.deepInk.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppTheme.deepInk : AppTheme.slateText,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _FlowPill extends StatelessWidget {
  final Color dotColor;
  final String label;
  final String value;

  const _FlowPill({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.white),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '$label $value',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepInk,
                  fontFeatures: AppTheme.tabularFigures,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionSquircle extends StatelessWidget {
  final FaIconData icon;
  final String label;
  final VoidCallback? onTap;

  const _QuickActionSquircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedTap(
        onTap: onTap ?? () {},
        child: Container(
          height: 76,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.76),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.white),
            boxShadow: [
              BoxShadow(
                color: AppTheme.deepInk.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(icon, size: 18, color: AppTheme.deepInk),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
