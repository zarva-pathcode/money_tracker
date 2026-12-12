import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Kartu opsi tambahan transaksi pengeluaran: Bayar dari Tabungan & Langganan Rutin.
class TransactionOptionsCard extends StatelessWidget {
  final List<PlanItem> plans;
  final bool payFromSavings;
  final PlanItem? selectedGoal;
  final ValueChanged<bool> onPayFromSavingsChanged;
  final ValueChanged<PlanItem?> onGoalChanged;
  final bool isSubscription;
  final bool showSubscriptionOption;
  final ValueChanged<bool> onSubscriptionChanged;

  const TransactionOptionsCard({
    super.key,
    required this.plans,
    required this.payFromSavings,
    required this.selectedGoal,
    required this.onPayFromSavingsChanged,
    required this.onGoalChanged,
    required this.isSubscription,
    this.showSubscriptionOption = true,
    required this.onSubscriptionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasPlans = plans.isNotEmpty;

    return GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 20,
      color: Colors.white.withValues(alpha: 0.82),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasPlans) ...[
            _OptionRow(
              icon: HugeIcons.strokeRoundedPiggyBank,
              label: 'Bayar dari Tabungan',
              value: payFromSavings,
              onChanged: onPayFromSavingsChanged,
            ),
            AnimatedSize(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              reverseDuration: AppMotion.resolveDuration(
                context,
                AppMotion.fast,
              ),
              curve: AppMotion.standard,
              alignment: Alignment.topCenter,
              child:
                  payFromSavings
                      ? Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: DropdownButtonFormField<PlanItem>(
                          initialValue: selectedGoal,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Pilih Tabungan',
                            labelStyle: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.mutedText,
                            ),
                            filled: true,
                            fillColor: AppTheme.scaffoldBg,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppTheme.trackNeutral,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppTheme.trackNeutral,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppTheme.electricCobalt,
                                width: 1.4,
                              ),
                            ),
                          ),
                          items:
                              plans.map((plan) {
                                final saldo = NumberFormat.compactCurrency(
                                  locale: 'id_ID',
                                  symbol: 'Rp',
                                  decimalDigits: 0,
                                ).format(plan.currentAmount);
                                return DropdownMenuItem(
                                  value: plan,
                                  child: Text(
                                    '${plan.title} · $saldo',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.deepInk,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                          onChanged: onGoalChanged,
                        ),
                      )
                      : const SizedBox.shrink(),
            ),
            Divider(
              height: 1,
              thickness: 1,
              indent: 54,
              endIndent: 14,
              color: AppTheme.trackNeutral.withValues(alpha: 0.6),
            ),
          ],
          if (showSubscriptionOption)
            _OptionRow(
              icon: HugeIcons.strokeRoundedRepeat,
              label: 'Langganan Rutin',
              value: isSubscription,
              onChanged: onSubscriptionChanged,
            ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _OptionRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              curve: AppMotion.standard,
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: value ? AppTheme.cobaltTint : AppTheme.scaffoldBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Center(
                child: HugeIcon(
                  icon: icon,
                  size: 15,
                  strokeWidth: 1.8,
                  color: value ? AppTheme.electricCobalt : AppTheme.slateText,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepInk,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            _SlimToggleSwitch(value: value),
          ],
        ),
      ),
    );
  }
}

class _SlimToggleSwitch extends StatelessWidget {
  final bool value;

  const _SlimToggleSwitch({required this.value});

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);
    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.standard,
      width: 38,
      height: 22,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: value ? AppTheme.electricCobalt : AppTheme.trackNeutral,
        borderRadius: BorderRadius.circular(11),
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: AppMotion.standard,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: AppTheme.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.deepInk.withValues(alpha: 0.14),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
