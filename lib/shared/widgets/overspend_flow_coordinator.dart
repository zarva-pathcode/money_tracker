import 'package:flutter/material.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/shared/widgets/overspend_bottom_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';

/// Mengoordinasikan UI konfirmasi overspend.
///
/// Domain validasi tetap murni di [CashBalanceService]; helper ini hanya
/// memilih dialog/sheet dan meneruskan alokasi ke callback eksekusi.
Future<bool> handleOverspendFlow({
  required BuildContext context,
  required ShortfallEvaluation evaluation,
  required List<PlanItem> plans,
  required Future<void> Function(Map<String, double> allocations)
  executeAllocations,
}) async {
  if (evaluation.isSufficient) return true;

  final usablePlans = plans
      .where((plan) => plan.currentAmount > 0)
      .toList(growable: false);

  if (evaluation.status != ShortfallStatus.needsSavingsOrDeficitConfirmation ||
      usablePlans.isEmpty) {
    return _confirmDeficit(context, evaluation);
  }

  final allocations = await showModalBottomSheet<Map<String, double>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (_) => OverspendBottomSheet(
          shortfall: evaluation.shortfall,
          plans: usablePlans,
          totalPlansBalance: evaluation.totalSavingsBalance,
          currentCash: evaluation.currentCash,
          cashNeeded: evaluation.cashNeeded,
        ),
  );

  if (allocations == null) return false;
  if (allocations.isNotEmpty) {
    await executeAllocations(allocations);
  }
  return true;
}

Future<bool> _confirmDeficit(
  BuildContext context,
  ShortfallEvaluation evaluation,
) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder:
        (dialogContext) => AlertDialog(
          title: const Text('Konfirmasi Saldo Minus'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kas tersedia: ${Formatters.formatCurrency(evaluation.currentCash)}',
              ),
              const SizedBox(height: 4),
              Text(
                'Kekurangan: ${Formatters.formatCurrency(evaluation.shortfall)}',
              ),
              const SizedBox(height: 4),
              Text(
                'Proyeksi saldo: '
                '${Formatters.formatCurrency(evaluation.projectedCashWithoutSavings)}',
              ),
              const SizedBox(height: 10),
              const Text('Transaksi akan tetap dicatat dengan saldo minus.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('deficit_confirm_button'),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Tetap Catat (Saldo Minus)'),
            ),
          ],
        ),
  );
  return proceed ?? false;
}
