import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Kartu ringkas Rencana Finansial di Tab Statistik.
class PlannerEntryCard extends StatelessWidget {
  const PlannerEntryCard({
    super.key,
    required this.activePlan,
    required this.onTap,
  });

  final FinancialPlanProfile? activePlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final plan = activePlan;
    final chosen = plan?.selectedOption;
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final title =
        plan == null
            ? 'Susun Rencana Finansial'
            : 'Rencana Aktif · ${chosen?.name ?? 'Diagnosis'}';
    final subtitle =
        plan == null
            ? 'Hitung jatah harian, dana darurat, & strategi arus kas'
            : chosen != null
            ? 'Skor ${plan.diagnosis.healthScore}/100 · Jatah ${currency.format(chosen.dailyAllowance)}/hari'
            : 'Skor ${plan.diagnosis.healthScore}/100 · Perlu evaluasi arus kas';

    final score = plan?.diagnosis.healthScore ?? 0;
    final (badgeColor, badgeBg) =
        plan == null
            ? (AppTheme.electricCobalt, AppTheme.cobaltTint)
            : plan.diagnosis.isDeficit
            ? (AppTheme.redDanger, AppTheme.redTint)
            : score >= 75
            ? (AppTheme.emeraldPositive, AppTheme.emeraldTint)
            : score >= 55
            ? (AppTheme.electricCobalt, AppTheme.cobaltTint)
            : (AppTheme.amberWarning, AppTheme.amberTint);

    return AnimatedTap(
      onTap: onTap,
      child: GlassCard(
        key: const Key('report_planner_entry_card'),
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: badgeColor.withValues(alpha: 0.22),
                ),
              ),
              child: Center(
                child:
                    plan == null
                        ? const HugeIcon(
                          icon: HugeIcons.strokeRoundedTarget02,
                          color: AppTheme.electricCobalt,
                          size: 18,
                          strokeWidth: 1.8,
                        )
                        : Text(
                          '$score',
                          style: TextStyle(
                            color: badgeColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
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
                    subtitle,
                    maxLines: 2,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color:
                    plan == null ? AppTheme.electricCobalt : AppTheme.deepInk,
                borderRadius: BorderRadius.circular(999),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  plan == null ? 'Susun' : 'Lihat',
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.white,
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
