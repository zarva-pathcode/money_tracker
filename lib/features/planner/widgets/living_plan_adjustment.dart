import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import 'plan_allocation_editor_sheet.dart';
import 'planner_revision_sheet.dart';

/// Membuka editor Living Plan: ubah pemasukan dan/atau porsi kategori.
Future<void> openLivingPlanAdjustment(
  BuildContext context,
  FinancialPlanProfile activePlan, {
  FinancialPlanCoreInput? updatedInput,
  FinancialDiagnosis? updatedDiagnosis,
}) async {
  final provider = context.read<FinancialPlanProvider>();
  final selected = activePlan.selectedOption;
  if (selected == null) return;

  final optionForEdit =
      selected.lockedCategories.isEmpty &&
              activePlan.lockedCategories.isNotEmpty
          ? selected.copyWith(lockedCategories: activePlan.lockedCategories)
          : selected;
  final edited = await showPlanAllocationEditorSheet(
    context,
    option: optionForEdit,
    input: updatedInput ?? activePlan.input,
    diagnosis: updatedDiagnosis ?? activePlan.diagnosis,
    allowIncomeEdit: true,
    showComparison: true,
    title: 'Sesuaikan Rencana',
    saveLabel: 'Simpan Rencana',
  );
  if (edited == null || !context.mounted) return;

  final updatedOptions = activePlan.options
      .map((option) => option.id == edited.option.id ? edited.option : option)
      .toList(growable: false);
  final updatedProfile = activePlan.copyWith(
    input: edited.input,
    diagnosis: edited.diagnosis,
    options: updatedOptions,
    selectedOptionId: edited.option.id,
    lockedCategories: edited.option.lockedCategories,
  );

  await provider.applyPlan(
    updatedProfile,
    selectedOptionId: edited.option.id,
  );
  if (!context.mounted) return;
  await _syncCategoryBudgetsIfNeeded(context, provider, edited.option);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      const SnackBar(
        content: Text('Rencana aktif berhasil diperbarui.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.deepInk,
      ),
    );
}

/// Membuka alur Diskusi / Sanggah AI untuk Rencana Aktif (Living Plan).
Future<void> openLivingPlanRevision(
  BuildContext context,
  FinancialPlanProfile activePlan, {
  FinancialPlanCoreInput? updatedInput,
  FinancialDiagnosis? updatedDiagnosis,
}) async {
  final provider = context.read<FinancialPlanProvider>();
  final selected = activePlan.selectedOption;
  if (selected == null) return;
  final optionForRevise =
      selected.lockedCategories.isEmpty &&
              activePlan.lockedCategories.isNotEmpty
          ? selected.copyWith(lockedCategories: activePlan.lockedCategories)
          : selected;
  final input = updatedInput ?? activePlan.input;
  final diagnosis = updatedDiagnosis ?? activePlan.diagnosis;

  final result = await showPlannerRevisionSheet(
    context,
    option: optionForRevise,
    input: input,
    diagnosis: diagnosis,
    planner: provider,
  );
  if (!context.mounted || result == null) return;

  final updatedOptions = activePlan.options
      .map(
        (option) =>
            option.id == result.sourceOptionId
                ? result.revisedOption
                : option,
      )
      .toList(growable: false);
  final updatedProfile = activePlan.copyWith(
    input: input,
    diagnosis: diagnosis,
    options: updatedOptions,
    selectedOptionId: result.revisedOption.id,
    lockedCategories: result.revisedOption.lockedCategories,
  );

  await provider.applyPlan(
    updatedProfile,
    selectedOptionId: result.revisedOption.id,
  );
  if (!context.mounted) return;
  await _syncCategoryBudgetsIfNeeded(context, provider, result.revisedOption);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      const SnackBar(
        content: Text('Rencana aktif berhasil diperbarui.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.deepInk,
      ),
    );
}

Future<void> _syncCategoryBudgetsIfNeeded(
  BuildContext context,
  FinancialPlanProvider provider,
  FinancialPlanOption option,
) async {
  if (provider.handlesCategoryBudgetSync) return;
  try {
    final budgetProvider = context.read<BudgetProvider>();
    for (final entry in option.categoryBudgets.entries) {
      final existing =
          budgetProvider.budgets
              .where(
                (budget) =>
                    BudgetProvider.normalizeCategory(budget.category) ==
                    BudgetProvider.normalizeCategory(entry.key),
              )
              .firstOrNull;
      if (entry.value <= 0) {
        if (existing != null) {
          await budgetProvider.deleteBudget(existing.id);
        }
        continue;
      }
      if (existing != null) {
        await budgetProvider.updateBudget(
          BudgetItem(
            id: existing.id,
            category: existing.category,
            limitAmount: entry.value.toDouble(),
            threshold: existing.threshold,
            granularity: 'monthly',
          ),
        );
      } else {
        await budgetProvider.addBudget(
          BudgetItem(
            id: 'plan_${entry.key}_${DateTime.now().microsecondsSinceEpoch}',
            category: entry.key,
            limitAmount: entry.value.toDouble(),
            threshold: 80.0,
            granularity: 'monthly',
          ),
        );
      }
    }
  } catch (_) {
    // BudgetProvider tidak tersedia pada konteks pemanggil tertentu.
  }
}

/// Kartu ringkas Rencana Aktif di halaman Rencana.
class ActivePlanSummaryCard extends StatelessWidget {
  const ActivePlanSummaryCard({
    super.key,
    required this.activePlan,
  });

  final FinancialPlanProfile activePlan;

  @override
  Widget build(BuildContext context) {
    final option = activePlan.selectedOption;
    if (option == null) return const SizedBox.shrink();
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final targetText =
        activePlan.input.customGoalAmount > 0 &&
                activePlan.input.primaryGoal ==
                    PrimaryFinancialGoal.specificTarget
            ? '${activePlan.input.customGoalName} · '
                '${option.customGoalEtaMonths == null ? 'belum tercapai' : '${option.customGoalEtaMonths} bln'}'
            : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: GlassCard(
        key: const Key('planner_active_summary_card'),
        borderRadius: 20,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ringkasan Rencana Aktif',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    option.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppTheme.electricCobalt,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Jatah ${currency.format(option.dailyAllowance)}/hari · '
              'Tabungan ${currency.format(option.savingAmount)}/bulan',
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            if (targetText != null) ...[
              const SizedBox(height: 4),
              Text(
                'Target: $targetText',
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 11.5,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('planner_adjust_button'),
              onPressed: () => openLivingPlanAdjustment(context, activePlan),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepInk,
                minimumSize: const Size.fromHeight(40),
                side: const BorderSide(color: AppTheme.trackNeutral),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Sesuaikan Rencana',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('planner_ai_revision_button'),
              onPressed: () => openLivingPlanRevision(context, activePlan),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepInk,
                minimumSize: const Size.fromHeight(40),
                side: const BorderSide(color: AppTheme.trackNeutral),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Diskusi / Sanggah AI',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
