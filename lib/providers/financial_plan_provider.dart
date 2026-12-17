import 'package:flutter/foundation.dart';

import '../features/planner/models/planner_revision.dart';
import '../models/ai_chat.dart';
import '../models/financial_plan.dart';
import '../services/financial_plan_storage_service.dart';
import '../services/financial_planner_engine.dart';
import '../services/gateway_planner_service.dart';

typedef ApplyCategoryBudgetsCallback =
    Future<void> Function(Map<String, int> categoryBudgets);

typedef ApplySavingsGoalCallback =
    Future<void> Function(FinancialPlanCoreInput input);

/// Mengelola state Hybrid Smart Financial Planner (aktif, draf, AI, & sinkronisasi).
class FinancialPlanProvider extends ChangeNotifier {
  FinancialPlanProvider({
    required FinancialPlanStorageService storage,
    required PlannerAiService aiService,
    ApplyCategoryBudgetsCallback? onApplyCategoryBudgets,
    ApplySavingsGoalCallback? onApplySavingsGoal,
    DateTime Function()? now,
  }) : _storage = storage,
       _aiService = aiService,
       _onApplyCategoryBudgets = onApplyCategoryBudgets,
       _onApplySavingsGoal = onApplySavingsGoal,
       _now = now ?? DateTime.now {
    _ready = load();
  }

  final FinancialPlanStorageService _storage;
  final PlannerAiService _aiService;
  final ApplyCategoryBudgetsCallback? _onApplyCategoryBudgets;
  final ApplySavingsGoalCallback? _onApplySavingsGoal;
  final DateTime Function() _now;

  FinancialPlanProfile? _activePlan;
  FinancialPlanDraft? _draft;
  bool _isLoading = false;
  bool _isApplying = false;
  bool _isRevising = false;
  bool _disposed = false;
  late final Future<void> _ready;

  FinancialPlanProfile? get activePlan => _activePlan;
  FinancialPlanDraft? get draft => _draft;
  Future<void> get ready => _ready;
  bool get isLoading => _isLoading;
  bool get isApplying => _isApplying;
  bool get isRevising => _isRevising;
  bool get handlesSavingsGoalSync => _onApplySavingsGoal != null;
  bool get handlesCategoryBudgetSync => _onApplyCategoryBudgets != null;

  Future<void> load() async {
    final loadedPlan = await _storage.loadActivePlan();
    final loadedDraft = await _storage.loadDraft();
    if (_disposed) return;
    _activePlan = loadedPlan;
    _draft = loadedDraft;
    _notify();
  }

  Future<void> saveDraft(FinancialPlanDraft draft) async {
    _draft = draft;
    await _storage.saveDraft(draft);
    _notify();
  }

  Future<void> clearDraft() async {
    _draft = null;
    await _storage.clearDraft();
    _notify();
  }

  Future<PlannerFollowUpResult> fetchFollowUp(
    FinancialPlanCoreInput input,
  ) async {
    final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
    _isLoading = true;
    _notify();
    try {
      return await _aiService.fetchFollowUp(input: input, diagnosis: diagnosis);
    } finally {
      if (!_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  Future<(FinancialPlanProfile?, PlannerGenerateFailure?)> generateAiProfile({
    required FinancialPlanCoreInput input,
    required List<PlannerFollowUpAnswer> answers,
  }) async {
    final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
    if (diagnosis.isDeficit) {
      return (
        _buildProfile(
          input: input,
          diagnosis: diagnosis,
          options: const <FinancialPlanOption>[],
          isAiPersonalized: true,
          answers: answers,
        ),
        null,
      );
    }

    _isLoading = true;
    _notify();
    try {
      final result = await _aiService.generatePlan(
        input: input,
        diagnosis: diagnosis,
        answers: answers,
      );
      switch (result) {
        case PlannerGenerateSuccess(:final options, :final meta):
          final hydrated = FinancialPlannerEngine.hydrateAiPlan(input, options);
          return (
            _buildProfile(
              input: input,
              diagnosis: diagnosis,
              options: hydrated,
              isAiPersonalized: true,
              meta: meta,
              answers: answers,
            ),
            null,
          );
        case PlannerGenerateFailure():
          return (null, result);
        case PlannerGenerateCancelled():
          return (null, null);
      }
    } finally {
      if (!_disposed) {
        _isLoading = false;
        _notify();
      }
    }
  }

  FinancialPlanProfile generateStandardProfile(
    FinancialPlanCoreInput input, {
    List<PlannerFollowUpAnswer> answers = const <PlannerFollowUpAnswer>[],
  }) {
    final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
    final options =
        diagnosis.isDeficit
            ? const <FinancialPlanOption>[]
            : FinancialPlannerEngine.generateStandardPlan(input);
    return _buildProfile(
      input: input,
      diagnosis: diagnosis,
      options: options,
      isAiPersonalized: false,
      answers: answers,
    );
  }

  Future<PlannerRevisionResult> revisePlan({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required FinancialPlanOption currentOption,
    required String userFeedback,
    List<PlannerRevisionTurn> revisionHistory = const <PlannerRevisionTurn>[],
    AiChatMode mode = AiChatMode.fast,
  }) async {
    final revisionAi =
        _aiService is PlannerRevisionService
            ? _aiService as PlannerRevisionService
            : null;
    if (revisionAi == null) {
      throw const PlannerRevisionException(
        code: 'UNSUPPORTED',
        message: 'Layanan sanggahan rencana belum tersedia.',
        retryable: false,
      );
    }
    _isRevising = true;
    _notify();
    try {
      return await revisionAi.revisePlan(
        input: input,
        diagnosis: diagnosis,
        currentOption: currentOption,
        userFeedback: userFeedback,
        revisionHistory: revisionHistory,
        mode: mode,
      );
    } finally {
      if (!_disposed) {
        _isRevising = false;
        _notify();
      }
    }
  }

  Future<void> applyPlan(
    FinancialPlanProfile profile, {
    required String selectedOptionId,
  }) async {
    _isApplying = true;
    _notify();
    try {
      final now = _now();
      final selected = profile.copyWith(selectedOptionId: selectedOptionId);
      final chosen = selected.selectedOption;
      final nextLocked =
          chosen != null && chosen.lockedCategories.isNotEmpty
              ? chosen.lockedCategories
              : profile.lockedCategories;
      final updated = selected.copyWith(
        updatedAt: now,
        lockedCategories: nextLocked,
      );
      await _storage.saveActivePlan(updated);
      await _storage.clearDraft();
      _activePlan = updated;
      _draft = null;
      if (chosen != null && _onApplyCategoryBudgets != null) {
        await _onApplyCategoryBudgets(chosen.categoryBudgets);
      }
      if (_onApplySavingsGoal != null) {
        await _onApplySavingsGoal(updated.input);
      }
    } finally {
      if (!_disposed) {
        _isApplying = false;
        _notify();
      }
    }
  }

  Future<void> clearPlan() async {
    await _storage.clearActivePlan();
    _activePlan = null;
    _notify();
  }

  /// Menyimpan profil aktif tanpa menjalankan callback sampingan.
  ///
  /// Dipakai oleh `AgenticPlanExecutor` yang menyinkronkan anggaran, target,
  /// dan langganan secara terkoordinasi agar bisa di-rollback utuh.
  Future<void> saveActiveProfile(
    FinancialPlanProfile profile, {
    bool clearDraft = true,
  }) async {
    await _storage.saveActivePlan(profile);
    if (clearDraft) {
      await _storage.clearDraft();
      _draft = null;
    }
    _activePlan = profile;
    _notify();
  }

  /// Mengembalikan `activePlan` ke snapshot sebelumnya; null menghapusnya.
  Future<void> restoreActiveProfile(FinancialPlanProfile? profile) async {
    if (profile == null) {
      await _storage.clearActivePlan();
      _activePlan = null;
    } else {
      await _storage.saveActivePlan(profile);
      _activePlan = profile;
    }
    _notify();
  }

  void cancelRequest() {
    _aiService.cancel();
    if (_isLoading || _isRevising) {
      _isLoading = false;
      _isRevising = false;
      _notify();
    }
  }

  FinancialPlanProfile _buildProfile({
    required FinancialPlanCoreInput input,
    required FinancialDiagnosis diagnosis,
    required List<FinancialPlanOption> options,
    required bool isAiPersonalized,
    AiResponseMeta? meta,
    List<PlannerFollowUpAnswer> answers = const <PlannerFollowUpAnswer>[],
  }) {
    final now = _now();
    final recommended = options.where((o) => o.isRecommended).firstOrNull;
    final defaultId =
        recommended?.id ?? (options.isNotEmpty ? options.first.id : '');
    return FinancialPlanProfile(
      id: 'plan_${now.microsecondsSinceEpoch}',
      createdAt: now,
      updatedAt: now,
      input: input,
      diagnosis: diagnosis,
      options: options,
      selectedOptionId: defaultId,
      isAiPersonalized: isAiPersonalized,
      meta: meta,
      followUpAnswers: answers,
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _aiService.cancel();
    super.dispose();
  }
}
