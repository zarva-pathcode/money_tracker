import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Hero Home bergaya Clean Open Glass (60-30-10 Electric Cobalt):
/// Mode switcher kaca, tombol sembunyikan saldo, nominal utama tnum,
/// 2 pil arus kas operasional, dan 4 Glass Quick Action Squircles.
class HomeHeroCard extends StatelessWidget {
  final bool showKekayaanMode;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilter;
  final VoidCallback? onAddExpenseTap;
  final VoidCallback? onScanTap;
  final VoidCallback? onSavingsTap;
  final VoidCallback? onAiTap;
  final bool isActive;

  const HomeHeroCard({
    super.key,
    required this.showKekayaanMode,
    required this.onModeChanged,
    this.onFilterTap,
    this.hasActiveFilter = false,
    this.onAddExpenseTap,
    this.onScanTap,
    this.onSavingsTap,
    this.onAiTap,
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer4<
      ExpenseProvider,
      AnalysisProvider,
      PlanProvider,
      SettingsProvider
    >(
      builder: (
        context,
        provider,
        analysisProvider,
        planProvider,
        settings,
        _,
      ) {
        final showKekayaan = showKekayaanMode;
        final hideAmount = settings.hideAmount;
        final payDay = settings.periodStartDay;

        final periodFlow = analysisProvider.getPeriodOperationalFlow(payDay);
        final flowIncome = periodFlow.income;
        final flowExpenses = periodFlow.expenses;
        final flowBalance = periodFlow.net;

        final availableCash = analysisProvider.availableCash;
        final totalGoals = planProvider.plans.fold<double>(
          0,
          (sum, p) => sum + p.currentAmount,
        );
        final totalWealth = availableCash + totalGoals;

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

        final heroLabel = showKekayaan ? 'Total Kekayaan' : 'Saldo Tersedia';
        final heroValue = showKekayaan ? totalWealth : availableCash;

        return StaggeredEntrance(
          index: 0,
          active: isActive,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mode Switcher Kaca + Tombol Filter (rata kanan)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 236),
                        child: Container(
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
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactilePress(
                      key: const Key('home_filter_toggle'),
                      onTap: onFilterTap,
                      pressedScale: TactilePress.buttonScale,
                      enableHaptic: true,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color:
                              hasActiveFilter
                                  ? AppTheme.cobaltTint
                                  : Colors.white.withValues(alpha: 0.72),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                hasActiveFilter
                                    ? AppTheme.electricCobalt.withValues(
                                      alpha: 0.4,
                                    )
                                    : AppTheme.white,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.deepInk.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedFilterHorizontal,
                              color:
                                  hasActiveFilter
                                      ? AppTheme.electricCobalt
                                      : AppTheme.deepInk,
                              size: 18,
                              strokeWidth: 1.8,
                            ),
                            if (hasActiveFilter)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.electricCobalt,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Label & Nominal Hero + Tombol Visibility Responsif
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: RollingNumberText(
                        value: heroValue,
                        formatter: (v) => currencyFormat.format(v.round()),
                        isMasked: hideAmount,
                        maskedText: 'Rp •••••',
                        animateOnMount: true,
                        alignment: Alignment.centerLeft,
                        style: const TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactilePress(
                      key: const Key('home_visibility_toggle'),
                      onTap: () => settings.setHideAmount(!hideAmount),
                      pressedScale: TactilePress.buttonScale,
                      enableHaptic: true,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.72),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.white),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.deepInk.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: HugeIcon(
                            icon:
                                hideAmount
                                    ? HugeIcons.strokeRoundedViewOffSlash
                                    : HugeIcons.strokeRoundedView,
                            color: AppTheme.slateText,
                            size: 17,
                            strokeWidth: 1.8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 2 Pil Kaca Arus Kas Operasional
                Row(
                  children:
                      showKekayaan
                          ? [
                            _FlowPill(
                              dotColor:
                                  flowBalance >= 0
                                      ? AppTheme.emeraldPositive
                                      : AppTheme.redDanger,
                              label: 'Arus Kas Periode',
                              value:
                                  hideAmount
                                      ? 'Rp •••'
                                      : compactFormat.format(flowBalance),
                            ),
                            const SizedBox(width: 10),
                            _FlowPill(
                              dotColor: AppTheme.electricCobalt,
                              label: 'Ditabung',
                              value:
                                  hideAmount
                                      ? 'Rp •••'
                                      : compactFormat.format(totalGoals),
                            ),
                          ]
                          : [
                            _FlowPill(
                              dotColor: AppTheme.emeraldPositive,
                              label: 'Masuk Periode',
                              value:
                                  hideAmount
                                      ? 'Rp •••'
                                      : '+${compactFormat.format(flowIncome)}',
                            ),
                            const SizedBox(width: 10),
                            _FlowPill(
                              dotColor: AppTheme.deepInk,
                              label: 'Keluar Periode',
                              value:
                                  hideAmount
                                      ? 'Rp •••'
                                      : '-${compactFormat.format(flowExpenses)}',
                            ),
                          ],
                ),

                // 4 Glass Quick Action Squircles
                if (onAddExpenseTap != null ||
                    onScanTap != null ||
                    onSavingsTap != null ||
                    onAiTap != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _QuickActionSquircle(
                        key: const Key('home_add_expense_action'),
                        icon: HugeIcons.strokeRoundedAdd01,
                        label: 'Catat',
                        onTap: onAddExpenseTap,
                      ),
                      const SizedBox(width: 10),
                      _QuickActionSquircle(
                        icon: HugeIcons.strokeRoundedScan,
                        label: 'Scan',
                        onTap: onScanTap,
                      ),
                      const SizedBox(width: 10),
                      _QuickActionSquircle(
                        icon: HugeIcons.strokeRoundedWallet01,
                        label: 'Tabung',
                        onTap: onSavingsTap,
                      ),
                      const SizedBox(width: 10),
                      _QuickActionSquircle(
                        key: const Key('home_ai_action'),
                        icon: HugeIcons.strokeRoundedAnalytics01,
                        label: 'Tanya AI',
                        onTap: onAiTap,
                      ),
                    ],
                  ),
                ],
              ],
            ),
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
            boxShadow:
                selected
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: selected ? AppTheme.deepInk : AppTheme.slateText,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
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
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$label $value',
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.deepInk,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionSquircle extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback? onTap;

  const _QuickActionSquircle({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TactilePress(
        pressedScale: TactilePress.cardScale,
        enableHaptic: true,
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
              HugeIcon(
                icon: icon,
                size: 21,
                color: AppTheme.deepInk,
                strokeWidth: 1.8,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.deepInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
