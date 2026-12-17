import 'dart:math' as math;

import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/models/agentic_execution_receipt.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';
import 'package:money_tracker/services/plan_revision_diff.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:uuid/uuid.dart';

/// Hasil hidrasi deterministik proposal AI menjadi nominal Rupiah.
class AgenticProposalHydration {
  const AgenticProposalHydration({
    required this.input,
    required this.diagnosis,
    required this.option,
    this.beforeOption,
    this.diff,
    this.customGoal,
    this.mutationGoal,
    this.recurringSuggestions = const <ChatRecurringSuggestion>[],
    this.respectedLockedCategories = const <String>{},
    this.activePlanAvailable = true,
  });

  final FinancialPlanCoreInput input;
  final FinancialDiagnosis diagnosis;
  final FinancialPlanOption option;
  final FinancialPlanOption? beforeOption;
  final PlannerRevisionDiff? diff;

  /// Target untuk ditampilkan di kartu (termasuk target aktif untuk revisi).
  final ChatCustomGoal? customGoal;

  /// Target yang benar-benar dibuat/diperbarui saat eksekusi.
  ///
  /// Revisi tanpa `customGoalUpdate` tidak boleh menyentuh target tabungan.
  final ChatCustomGoal? mutationGoal;
  final List<ChatRecurringSuggestion> recurringSuggestions;
  final Set<String> respectedLockedCategories;
  final bool activePlanAvailable;

  bool get isRevision => beforeOption != null;
  int? get targetMonths =>
      customGoal == null ? null : option.customGoalEtaMonths;
}

/// Mesin murni hidrasi proposal dan eksekusi atomik + rollback.
class AgenticPlanExecutor {
  AgenticPlanExecutor({
    required FinancialPlanProvider financialPlanProvider,
    required BudgetProvider budgetProvider,
    required PlanProvider planProvider,
    required SubscriptionProvider subscriptionProvider,
    DateTime Function()? now,
  }) : _financialPlanProvider = financialPlanProvider,
       _budgetProvider = budgetProvider,
       _planProvider = planProvider,
       _subscriptionProvider = subscriptionProvider,
       _now = now ?? DateTime.now;

  final FinancialPlanProvider _financialPlanProvider;
  final BudgetProvider _budgetProvider;
  final PlanProvider _planProvider;
  final SubscriptionProvider _subscriptionProvider;
  final DateTime Function() _now;
  int _sequence = 0;

  /// Mengubah proposal AI menjadi nominal Rupiah deterministik.
  static AgenticProposalHydration hydrateProposal(
    ChatAction action, {
    FinancialPlanProfile? activePlan,
  }) {
    if (action is ChatProposePlanAction) {
      return _hydratePlan(action);
    }
    if (action is ChatProposeRevisionAction) {
      return _hydrateRevision(action, activePlan: activePlan);
    }
    throw ArgumentError('Aksi bukan proposal rencana.');
  }

  static AgenticProposalHydration _hydratePlan(ChatProposePlanAction action) {
    final input = _inputFromInferredProfile(action.inferredProfile);
    final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
    final categories = _categoriesFromDraft(action.planOption);
    final hydrated = FinancialPlannerEngine.hydrateAiPlan(
      input,
      <AiPlannerOptionDraft>[action.planOption],
      categories: categories,
    );
    final option =
        hydrated.isNotEmpty
            ? hydrated.first
            : _zeroOption(action.planOption, diagnosis, categories);
    return AgenticProposalHydration(
      input: input,
      diagnosis: diagnosis,
      option: option,
      customGoal: action.inferredProfile.customGoal,
      mutationGoal: action.inferredProfile.customGoal,
      recurringSuggestions: action.inferredProfile.recurringSuggestions,
    );
  }

  static AgenticProposalHydration _hydrateRevision(
    ChatProposeRevisionAction action, {
    FinancialPlanProfile? activePlan,
  }) {
    final baseInput = activePlan?.input ?? const FinancialPlanCoreInput();
    final baseDiagnosis =
        activePlan?.diagnosis ??
        FinancialPlannerEngine.calculateDiagnosis(baseInput);
    final effectiveInput = _applyCustomGoalUpdate(
      baseInput,
      action.customGoalUpdate,
    );
    final diagnosis =
        effectiveInput == baseInput
            ? baseDiagnosis
            : FinancialPlannerEngine.calculateDiagnosis(effectiveInput);
    final current =
        activePlan?.selectedOption ??
        _zeroOption(
          action.revisedOption,
          baseDiagnosis,
          _categoriesFromDraft(action.revisedOption),
        );
    final locked = <String>{
      ...?activePlan?.lockedCategories,
      ...current.lockedCategories,
      ...action.respectedLockedCategories,
    };
    final option = PlannerRevisionDiffEngine.hydrateRevision(
      input: effectiveInput,
      diagnosis: diagnosis,
      current: current,
      draft: action.revisedOption,
      lockedCategories: locked,
    );
    final diff =
        activePlan == null
            ? null
            : PlannerRevisionDiffEngine.compare(
              input: effectiveInput,
              diagnosis: diagnosis,
              before: current,
              after: option,
              respectedLockedCategories: action.respectedLockedCategories,
            );
    final customGoal = _resolveCustomGoal(action.customGoalUpdate, baseInput);
    return AgenticProposalHydration(
      input: effectiveInput,
      diagnosis: diagnosis,
      option: option,
      beforeOption: activePlan == null ? null : current,
      diff: diff,
      customGoal: customGoal,
      mutationGoal: action.customGoalUpdate,
      recurringSuggestions: action.recurringSuggestions,
      respectedLockedCategories: action.respectedLockedCategories,
      activePlanAvailable: activePlan != null,
    );
  }

  static ChatCustomGoal? _resolveCustomGoal(
    ChatCustomGoal? update,
    FinancialPlanCoreInput baseInput,
  ) {
    if (update != null) return update;
    if (baseInput.hasCustomGoal) {
      return ChatCustomGoal(
        name: baseInput.customGoalName,
        targetAmount: baseInput.customGoalAmount,
        targetMonths:
            baseInput.customGoalMonths > 0 ? baseInput.customGoalMonths : null,
      );
    }
    return null;
  }

  static FinancialPlanCoreInput _applyCustomGoalUpdate(
    FinancialPlanCoreInput input,
    ChatCustomGoal? update,
  ) {
    if (update == null) return input;
    return input.copyWith(
      primaryGoal: PrimaryFinancialGoal.specificTarget,
      customGoalName: update.name,
      customGoalAmount: update.targetAmount,
      customGoalMonths: update.targetMonths ?? 0,
    );
  }

  static FinancialPlanCoreInput _inputFromInferredProfile(
    ChatInferredProfile profile,
  ) {
    var remaining = profile.fixedObligations;
    var housing = 0;
    var debt = 0;
    var hasDebt = false;
    for (final suggestion in profile.recurringSuggestions) {
      if (remaining <= 0) break;
      final amount = math.min(suggestion.amount, remaining);
      if (amount <= 0) continue;
      final lower = suggestion.name.toLowerCase();
      final isHousing =
          lower.contains('kos') ||
          lower.contains('sewa') ||
          lower.contains('kontrakan') ||
          lower.contains('apartemen') ||
          lower.contains('rumah') ||
          lower.contains('boarding');
      final isDebt =
          lower.contains('cicilan') ||
          lower.contains('kredit') ||
          lower.contains('pinjam') ||
          lower.contains('utang') ||
          lower.contains('motor') ||
          lower.contains('mobil');
      if (isHousing && housing == 0) {
        housing += amount;
        remaining -= amount;
      } else if (isDebt) {
        debt += amount;
        hasDebt = true;
        remaining -= amount;
      }
    }
    final other = math.max(0, remaining);
    final goal = profile.customGoal;
    return FinancialPlanCoreInput(
      incomeStability: switch (profile.incomeType) {
        'variable' || 'freelance' || 'mixed' => IncomeStability.freelance,
        'business' => IncomeStability.business,
        _ => IncomeStability.fixed,
      },
      monthlyIncome: profile.monthlyIncome,
      housingCost: housing,
      otherFixedCost: other,
      hasActiveDebt: hasDebt,
      monthlyDebtPayment: debt,
      primaryGoal:
          goal != null
              ? PrimaryFinancialGoal.specificTarget
              : PrimaryFinancialGoal.emergencyFund,
      customGoalName: goal?.name ?? '',
      customGoalAmount: goal?.targetAmount ?? 0,
      customGoalMonths: goal?.targetMonths ?? 0,
    );
  }

  static List<String> _categoriesFromDraft(AiPlannerOptionDraft draft) {
    final categories = <String>[];
    for (final raw in draft.categoryWeights.keys) {
      final key = raw.trim();
      if (key.isEmpty || key == PlanRebalancer.savingCategory) continue;
      if (!categories.contains(key)) categories.add(key);
      if (categories.length >= 12) break;
    }
    return categories.isEmpty
        ? Constants.manualExpenseCategories
        : categories;
  }

  static FinancialPlanOption _zeroOption(
    AiPlannerOptionDraft draft,
    FinancialDiagnosis diagnosis,
    List<String> categories,
  ) {
    return FinancialPlanOption(
      id: draft.id,
      name: draft.name.trim().isEmpty ? 'Rencana AI' : draft.name,
      tagline: draft.tagline,
      isRecommended: draft.isRecommended,
      fixedAmount: diagnosis.totalFixedObligations,
      variableAmount: 0,
      lifestyleAmount: 0,
      savingAmount: 0,
      dailyAllowance: 0,
      savingsRate: 0,
      emergencyFundEtaMonths: diagnosis.emergencyFundGap == 0 ? 0 : null,
      customGoalEtaMonths: null,
      categoryBudgets: <String, int>{
        for (final category in categories) category: 0,
      },
      rationale: draft.rationale,
      actionSteps: draft.actionSteps,
      framework: draft.framework,
      tradeOff: draft.tradeOff,
      categoryRationales: draft.categoryRationales,
      lockedCategories: draft.lockedCategories,
    );
  }

  /// Mengubah opsi hasil editor manual kembali menjadi draf bobot proposal.
  static AiPlannerOptionDraft draftFromEditedOption({
    required AiPlannerOptionDraft original,
    required FinancialPlanOption edited,
  }) {
    final allocatable = PlanRebalancer.allocatableIncomeFor(edited);
    var variable = edited.variableAmount.toDouble();
    var lifestyle = edited.lifestyleAmount.toDouble();
    var saving = edited.savingAmount.toDouble();
    final mainTotal = variable + lifestyle + saving;
    if (allocatable <= 0 || mainTotal <= 0) {
      variable = original.variableWeight;
      lifestyle = original.lifestyleWeight;
      saving = original.savingWeight;
    } else {
      variable = variable / mainTotal;
      lifestyle = lifestyle / mainTotal;
      saving = saving / mainTotal;
    }
    final categoryWeights = <String, double>{};
    var spendingTotal = 0;
    for (final entry in edited.categoryBudgets.entries) {
      final key = entry.key.trim();
      if (key.isEmpty || key == PlanRebalancer.savingCategory) continue;
      final amount = math.max(0, entry.value);
      if (amount <= 0) continue;
      categoryWeights[key] = amount.toDouble();
      spendingTotal += amount;
    }
    if (spendingTotal > 0) {
      for (final key in categoryWeights.keys.toList(growable: false)) {
        categoryWeights[key] = categoryWeights[key]! / spendingTotal;
      }
    } else {
      categoryWeights.addAll(original.categoryWeights);
    }
    return AiPlannerOptionDraft(
      id: original.id,
      name: original.name,
      tagline: original.tagline,
      isRecommended: original.isRecommended,
      variableWeight: variable,
      lifestyleWeight: lifestyle,
      savingWeight: saving,
      categoryWeights: categoryWeights,
      rationale: original.rationale,
      actionSteps: original.actionSteps,
      framework: original.framework,
      tradeOff: original.tradeOff,
      categoryRationales: original.categoryRationales,
      lockedCategories: edited.lockedCategories,
    );
  }

  /// Menjalankan proposal secara atomik. Hanya dipanggil setelah persetujuan.
  Future<AgenticExecutionReceipt> executeProposal({
    required ChatAction action,
    AiPlannerOptionDraft? adjustedOption,
    List<ChatRecurringSuggestion>? selectedRecurringSuggestions,
  }) async {
    final effectiveAction = switch (action) {
      ChatProposePlanAction() when adjustedOption != null =>
        action.copyWith(planOption: adjustedOption),
      ChatProposeRevisionAction() when adjustedOption != null =>
        action.copyWith(revisedOption: adjustedOption),
      _ => action,
    };
    if (effectiveAction is! ChatProposePlanAction &&
        effectiveAction is! ChatProposeRevisionAction) {
      throw ArgumentError('Aksi tidak dapat dieksekusi.');
    }
    final activePlan = _financialPlanProvider.activePlan;
    if (effectiveAction is ChatProposeRevisionAction && activePlan == null) {
      throw StateError('Rencana aktif belum tersedia untuk revisi.');
    }
    final hydration = hydrateProposal(
      effectiveAction,
      activePlan: activePlan,
    );
    final now = _now();
    final goal = hydration.mutationGoal;
    final goalValid = _validGoal(goal);
    final goalName = goalValid ? goal!.name.trim() : null;
    final existingGoal =
        goalValid
            ? _planProvider.plans
                .where(
                  (plan) =>
                      !plan.isArchived &&
                      plan.title.trim().toLowerCase() == goalName!.toLowerCase(),
                )
                .firstOrNull
            : null;
    final newGoalId =
        goalValid && existingGoal == null ? const Uuid().v4() : null;

    final selectedRecurring = _selectedRecurring(
      hydration.recurringSuggestions,
      selectedRecurringSuggestions,
    );
    final existingTitles = _subscriptionProvider.subscriptions
        .map((sub) => sub.title.trim().toLowerCase())
        .toSet();
    final newRecurring = <Subscription>[];
    final duplicateRecurringTitles = <String>[];
    final plannedTitles = <String>{};
    for (final suggestion in selectedRecurring) {
      if (!_validRecurring(suggestion)) continue;
      final normalized = suggestion.name.trim().toLowerCase();
      if (existingTitles.contains(normalized) ||
          !plannedTitles.add(normalized)) {
        duplicateRecurringTitles.add(suggestion.name.trim());
        continue;
      }
      newRecurring.add(
        _buildSubscription(suggestion, now: now, sequence: ++_sequence),
      );
    }

    final previousActivePlan = activePlan;
    final receipt = AgenticExecutionReceipt(
      appliedAt: now,
      dailyAllowance: hydration.option.dailyAllowance,
      summaryLines: const <String>[],
      previousActivePlan: previousActivePlan?.toStorageMap(),
      previousBudgets: _budgetProvider.budgets
          .map((budget) => Map<String, dynamic>.from(budget.toMap()))
          .toList(growable: false),
      previousGoalState:
          existingGoal == null
              ? null
              : Map<String, dynamic>.from(existingGoal.toMap()),
      createdGoalId: newGoalId,
      createdGoalTitle: newGoalId == null ? null : goalName,
      createdRecurringIds:
          newRecurring.map((sub) => sub.key).toList(growable: false),
      duplicateRecurringTitles:
          List<String>.unmodifiable(duplicateRecurringTitles),
    );

    try {
      final updatedProfile = _buildUpdatedProfile(
        action: effectiveAction,
        activePlan: previousActivePlan,
        hydration: hydration,
        now: now,
      );
      await _financialPlanProvider.saveActiveProfile(updatedProfile);
      await _syncBudgets(hydration.option.categoryBudgets, now: now);

      if (goalValid) {
        final targetDate = _deadlineFromMonths(goal!.targetMonths, now: now);
        if (existingGoal != null) {
          final updatedGoal = PlanItem(
            id: existingGoal.id,
            title: existingGoal.title,
            targetAmount: goal.targetAmount.toDouble(),
            currentAmount: existingGoal.currentAmount,
            colorValue: existingGoal.colorValue,
            iconCodePoint: existingGoal.iconCodePoint,
            targetDate: targetDate ?? existingGoal.targetDate,
            isArchived: existingGoal.isArchived,
          );
          await _planProvider.updatePlan(updatedGoal);
        } else {
          final newGoal = PlanItem(
            id: newGoalId!,
            title: goal.name.trim(),
            targetAmount: goal.targetAmount.toDouble(),
            currentAmount: 0,
            colorValue: 0xFF2563FF,
            iconCodePoint: Constants.planIcons.first.codePoint,
            targetDate: targetDate,
          );
          await _planProvider.addPlan(newGoal);
        }
      }

      for (final subscription in newRecurring) {
        await _subscriptionProvider.add(subscription);
      }

      final summary = <String>[
        'Rencana "${hydration.option.name}" diterapkan.',
        'Anggaran & Jatah Hari Ini diperbarui '
            '(${Formatters.formatRupiah(hydration.option.dailyAllowance.toDouble())}/hari).',
        if (goalValid)
          existingGoal == null
              ? 'Target "${goal!.name.trim()}" dibuat dengan saldo awal Rp 0.'
              : 'Target "${goal!.name.trim()}" diperbarui tanpa mengubah saldo terkumpul.',
        if (newRecurring.isNotEmpty)
          '${newRecurring.length} tagihan rutin ditambahkan.',
        if (duplicateRecurringTitles.isNotEmpty)
          '${duplicateRecurringTitles.join(', ')} sudah ada dan dilewati.',
      ];
      return receipt.copyWith(summaryLines: List<String>.unmodifiable(summary));
    } catch (_) {
      await _restoreFromReceipt(receipt);
      rethrow;
    }
  }

  /// Membatalkan eksekusi dan mengembalikan state ke snapshot semula.
  Future<AgenticExecutionReceipt> rollbackExecution(
    AgenticExecutionReceipt receipt,
  ) async {
    final notes = await _restoreFromReceipt(receipt);
    return receipt.copyWith(rollbackNotes: List<String>.unmodifiable(notes));
  }

  Future<List<String>> _restoreFromReceipt(
    AgenticExecutionReceipt receipt,
  ) async {
    final notes = <String>[];
    await _financialPlanProvider.restoreActiveProfile(
      receipt.previousProfile,
    );
    await _restoreBudgets(receipt.previousBudgetItems);

    final createdGoalId = receipt.createdGoalId;
    if (createdGoalId != null) {
      final created =
          _planProvider.plans
              .where((plan) => plan.id == createdGoalId)
              .firstOrNull;
      if (created != null) {
        if (created.currentAmount > 0) {
          notes.add(
            'Target "${created.title}" dipertahankan karena sudah memiliki '
            'saldo setoran. Hapus manual jika tidak diperlukan.',
          );
        } else {
          await _planProvider.deletePlan(
            created.id,
            returnFundsToWallet: false,
          );
        }
      }
    }

    final previousGoal = receipt.previousGoal;
    if (previousGoal != null) {
      final current =
          _planProvider.plans
              .where((plan) => plan.id == previousGoal.id)
              .firstOrNull;
      if (current != null) {
        final restored = PlanItem(
          id: current.id,
          title: previousGoal.title,
          targetAmount: previousGoal.targetAmount,
          currentAmount: current.currentAmount,
          colorValue: previousGoal.colorValue,
          iconCodePoint: previousGoal.iconCodePoint,
          targetDate: previousGoal.targetDate,
          isArchived: previousGoal.isArchived,
        );
        await _planProvider.updatePlan(restored);
      }
    }

    for (final id in receipt.createdRecurringIds) {
      final exists =
          _subscriptionProvider.subscriptions.any((sub) => sub.key == id);
      if (exists) {
        await _subscriptionProvider.delete(id);
      }
    }
    return notes;
  }

  Future<void> _restoreBudgets(List<BudgetItem> previousBudgets) async {
    final previousIds = previousBudgets.map((b) => b.id).toSet();
    for (final budget in List<BudgetItem>.from(_budgetProvider.budgets)) {
      if (!previousIds.contains(budget.id)) {
        await _budgetProvider.deleteBudget(budget.id);
      }
    }
    for (final budget in previousBudgets) {
      final existing =
          _budgetProvider.budgets
              .where((item) => item.id == budget.id)
              .firstOrNull;
      if (existing != null) {
        await _budgetProvider.updateBudget(budget);
      } else {
        await _budgetProvider.addBudget(budget);
      }
    }
  }

  Future<void> _syncBudgets(
    Map<String, int> categoryBudgets, {
    required DateTime now,
  }) async {
    for (final entry in categoryBudgets.entries) {
      final category = entry.key.trim();
      if (category.isEmpty) continue;
      final existing =
          _budgetProvider.budgets
              .where(
                (budget) =>
                    BudgetProvider.normalizeCategory(budget.category) ==
                    BudgetProvider.normalizeCategory(category),
              )
              .firstOrNull;
      if (entry.value <= 0) {
        if (existing != null) {
          await _budgetProvider.deleteBudget(existing.id);
        }
        continue;
      }
      if (existing != null) {
        await _budgetProvider.updateBudget(
          BudgetItem(
            id: existing.id,
            category: existing.category,
            limitAmount: entry.value.toDouble(),
            threshold: existing.threshold,
            granularity: 'monthly',
          ),
        );
      } else {
        await _budgetProvider.addBudget(
          BudgetItem(
            id:
                'plan_${BudgetProvider.normalizeCategory(category)}_'
                '${now.microsecondsSinceEpoch}_${++_sequence}',
            category: category,
            limitAmount: entry.value.toDouble(),
            threshold: 80,
            granularity: 'monthly',
          ),
        );
      }
    }
  }

  FinancialPlanProfile _buildUpdatedProfile({
    required ChatAction action,
    required FinancialPlanProfile? activePlan,
    required AgenticProposalHydration hydration,
    required DateTime now,
  }) {
    final option = hydration.option;
    if (action is ChatProposeRevisionAction && activePlan != null) {
      var replaced = false;
      final options = activePlan.options.map((existing) {
        if (existing.id == option.id ||
            existing.id == activePlan.selectedOptionId) {
          replaced = true;
          return option;
        }
        return existing;
      }).toList(growable: true);
      if (!replaced) {
        options.add(option);
      }
      return activePlan.copyWith(
        updatedAt: now,
        input: hydration.input,
        diagnosis: hydration.diagnosis,
        options: List<FinancialPlanOption>.unmodifiable(options),
        selectedOptionId: option.id,
        lockedCategories: Set<String>.unmodifiable(option.lockedCategories),
      );
    }
    return FinancialPlanProfile(
      id: 'plan_${now.microsecondsSinceEpoch}',
      createdAt: now,
      updatedAt: now,
      input: hydration.input,
      diagnosis: hydration.diagnosis,
      options: <FinancialPlanOption>[option],
      selectedOptionId: option.id,
      isAiPersonalized: true,
      followUpAnswers:
          activePlan?.followUpAnswers ?? const <PlannerFollowUpAnswer>[],
      lockedCategories: Set<String>.unmodifiable(option.lockedCategories),
    );
  }

  List<ChatRecurringSuggestion> _selectedRecurring(
    List<ChatRecurringSuggestion> all,
    List<ChatRecurringSuggestion>? selected,
  ) {
    if (selected == null) return all;
    return selected;
  }

  static bool _validGoal(ChatCustomGoal? goal) {
    if (goal == null) return false;
    if (goal.name.trim().isEmpty) return false;
    return MoneyAmountValidator.validatePositive(
          goal.targetAmount.toDouble(),
        ) ==
        null;
  }

  static bool _validRecurring(ChatRecurringSuggestion suggestion) {
    if (suggestion.name.trim().isEmpty) return false;
    return MoneyAmountValidator.validatePositive(
          suggestion.amount.toDouble(),
        ) ==
        null;
  }

  Subscription _buildSubscription(
    ChatRecurringSuggestion suggestion, {
    required DateTime now,
    required int sequence,
  }) {
    final day = (suggestion.billingDay ?? 1).clamp(1, 31);
    final nextDue = _nextDueDate(now, day);
    final lower = suggestion.name.toLowerCase();
    final category =
        lower.contains('spotify') ||
                lower.contains('netflix') ||
                lower.contains('youtube') ||
                lower.contains('hiburan') ||
                lower.contains('game')
            ? 'Hiburan'
            : 'Tagihan';
    final slug = suggestion.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeSlug = slug.isEmpty ? 'tagihan' : slug;
    final key =
        'agent_${safeSlug.length > 32 ? safeSlug.substring(0, 32) : safeSlug}_'
        '${now.microsecondsSinceEpoch}_$sequence';
    return Subscription(
      key: key,
      title: suggestion.name.trim(),
      category: category,
      amount: suggestion.amount.toDouble(),
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: nextDue,
      anchorDay: day,
      anchorMonth: nextDue.month,
      reminderEnabled: true,
      isActive: true,
      isConfirmed: true,
      isIgnored: false,
      source: SubscriptionSource.manual,
    );
  }

  static DateTime _nextDueDate(DateTime now, int day) {
    final today = DateTime(now.year, now.month, now.day);
    final candidate = _dateWithClampedDay(now.year, now.month, day);
    if (!candidate.isBefore(today)) return candidate;
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    return _dateWithClampedDay(nextMonth.year, nextMonth.month, day);
  }

  static DateTime _dateWithClampedDay(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day.clamp(1, lastDay));
  }

  static DateTime? _deadlineFromMonths(int? months, {required DateTime now}) {
    if (months == null || months <= 0) return null;
    final safeMonths = months.clamp(1, 1200);
    final monthIndex = now.month - 1 + safeMonths;
    final year = now.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    return _dateWithClampedDay(year, month, now.day);
  }
}
