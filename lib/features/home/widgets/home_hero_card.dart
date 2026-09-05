import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';

/// Hero card saldo Home dengan 2 mode:
/// **Uang Saya** (saldo all-time + arus kas periode) dan
/// **Total Kekayaan** (saldo + tabungan + arus kas).
class HomeHeroCard extends StatelessWidget {
  final bool showKekayaanMode;
  final ValueChanged<bool> onModeChanged;

  const HomeHeroCard({
    super.key,
    required this.showKekayaanMode,
    required this.onModeChanged,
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
        final usePeriod = payDay > 1;

        final flowIncome = usePeriod
            ? analysisProvider.getPeriodIncome(payDay)
            : provider.totalIncome;
        final flowExpenses = usePeriod
            ? analysisProvider.getPeriodExpenses(payDay)
            : provider.totalExpenses;
        final flowBalance = flowIncome - flowExpenses;

        final allTimeBal = analysisProvider.allTimeBalance;
        final totalGoals =
            planProvider.plans.fold<double>(0, (sum, p) => sum + p.currentAmount);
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

        String heroTitle;
        String displayAmount;
        Widget bottomSection;

        if (showKekayaan) {
          heroTitle = 'Total Kekayaan';
          displayAmount = hideAmount
              ? 'Rp •••••'
              : currencyFormat.format(totalWealth);
          bottomSection = Row(
            children: [
              _HeroRowItem(
                icon: FontAwesomeIcons.moneyBillWave,
                label: 'Arus Kas',
                amount: flowBalance,
                color: flowBalance >= 0 ? Colors.greenAccent : Colors.redAccent,
                hideAmount: hideAmount,
                compactFormat: compactFormat,
              ),
              const SizedBox(width: 16),
              _HeroRowItem(
                icon: FontAwesomeIcons.piggyBank,
                label: 'Ditabung',
                amount: totalGoals,
                color: Colors.amberAccent,
                hideAmount: hideAmount,
                compactFormat: compactFormat,
              ),
            ],
          );
        } else {
          heroTitle = 'Uang Saya';
          displayAmount = hideAmount
              ? 'Rp •••••'
              : currencyFormat.format(allTimeBal);
          bottomSection = Row(
            children: [
              _HeroRowItem(
                icon: FontAwesomeIcons.arrowDown,
                label: 'Pemasukan',
                amount: flowIncome,
                color: Colors.greenAccent,
                hideAmount: hideAmount,
                compactFormat: compactFormat,
              ),
              const SizedBox(width: 16),
              _HeroRowItem(
                icon: FontAwesomeIcons.arrowUp,
                label: 'Pengeluaran',
                amount: flowExpenses,
                color: Colors.redAccent,
                hideAmount: hideAmount,
                compactFormat: compactFormat,
              ),
            ],
          );
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                blurRadius: 25,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pill switcher mode saldo: Uang Saya / Total Kekayaan
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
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
              const SizedBox(height: 16),
              Text(
                heroTitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              // Balance + Eye
              Row(
                children: [
                  Text(
                    displayAmount,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => settings.setHideAmount(!hideAmount),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FaIcon(
                        hideAmount
                            ? FontAwesomeIcons.eyeSlash
                            : FontAwesomeIcons.eye,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(
                color: Colors.white.withValues(alpha: 0.2),
                height: 1,
              ),
              const SizedBox(height: 12),
              bottomSection,
            ],
          ),
          // Animasi masuk sekali jalan (tanpa infinite loop hemat CPU/baterai).
        ).animate().fadeIn(duration: 400.ms, curve: Curves.easeOut).slideY(
          begin: 0.08,
          end: 0,
          duration: 400.ms,
          curve: Curves.easeOutQuad,
        );
      },
    );
  }
}

/// Item pill switcher mode saldo di hero card (putih transparan).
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color:
                selected
                    ? Colors.white.withValues(alpha: 0.25)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kolom ringkas nominal bawah hero (label + ikon + angka compact).
class _HeroRowItem extends StatelessWidget {
  final FaIconData icon;
  final String label;
  final double amount;
  final bool hideAmount;
  final NumberFormat compactFormat;
  final Color color;

  const _HeroRowItem({
    required this.icon,
    required this.label,
    required this.amount,
    required this.hideAmount,
    required this.compactFormat,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.blue[200], fontSize: 12),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              FaIcon(
                icon,
                color: color.withValues(alpha: 0.7),
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                hideAmount ? 'Rp •••••' : compactFormat.format(amount),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
