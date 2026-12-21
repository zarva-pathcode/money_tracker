import 'dart:math' as math;

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';
import 'package:money_tracker/services/plan_revision_diff.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/period_helper.dart';
import 'package:money_tracker/utils/planner_revision_feedback_guard.dart';
import 'package:provider/provider.dart';

import 'planner_revision_sheet.dart' show activeAiChatMode;
import 'planner_ui_parts.dart' show PlannerAllocationBar;

/// Kartu detail strategi terpilih dengan metrik kunci, edit porsi inline,
/// dan panel sanggah AI inline tanpa bottom sheet.
class PlanResultDetailCard extends StatefulWidget {
  const PlanResultDetailCard({
    super.key,
    required this.option,
    required this.suggestedOption,
    required this.input,
    required this.diagnosis,
    required this.planner,
    required this.onOptionChanged,
  });

  final FinancialPlanOption option;
  final FinancialPlanOption suggestedOption;
  final FinancialPlanCoreInput input;
  final FinancialDiagnosis diagnosis;
  final FinancialPlanProvider? planner;

  /// Callback saat opsi berubah karena edit manual atau revisi AI.
  /// [previousId] adalah id opsi sebelum perubahan agar parent bisa mengganti
  /// opsi yang tepat meskipun AI mengembalikan id baru.
  final void Function(
    String previousId,
    FinancialPlanOption option,
    FinancialPlanOption suggestedOption,
  )
  onOptionChanged;

  @override
  State<PlanResultDetailCard> createState() => _PlanResultDetailCardState();
}

class _RevisionEntry {
  const _RevisionEntry({
    required this.beforeOption,
    required this.beforeSuggestedOption,
    required this.explanation,
    required this.respectedLockedCategories,
    required this.feedback,
  });

  final FinancialPlanOption beforeOption;
  final FinancialPlanOption beforeSuggestedOption;
  final PlannerRevisionExplanation explanation;
  final Set<String> respectedLockedCategories;
  final String feedback;
}

class _PlanResultDetailCardState extends State<PlanResultDetailCard> {
  static const List<String> _inspirations = <String>[
    'Pos makan terlalu mepet',
    'Kurangi hiburan, tambah tabungan',
    'Percepat target impian',
    'Fokus dana darurat',
  ];

  late FinancialPlanOption _currentOption;
  late FinancialPlanOption _suggestedOption;
  late Set<String> _locked;
  late final TextEditingController _feedbackController;

  final List<_RevisionEntry> _entries = <_RevisionEntry>[];
  bool _editMode = false;
  String? _editMessage;
  bool _isRevisionLoading = false;
  String? _validationMessage;
  String? _offTopicMessage;
  String? _transientErrorMessage;

  @override
  void initState() {
    super.initState();
    _currentOption = widget.option;
    _suggestedOption = widget.suggestedOption;
    _locked = Set<String>.from(widget.option.lockedCategories);
    _feedbackController = TextEditingController()
      ..addListener(_onFeedbackChanged);
  }

  @override
  void didUpdateWidget(covariant PlanResultDetailCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.option;
    if (identical(incoming, _currentOption)) {
      return;
    }
    // Opsi dipilih ulang dari luar (bukan hasil edit/revisi dari kartu ini).
    _currentOption = incoming;
    _suggestedOption = widget.suggestedOption;
    _locked = Set<String>.from(incoming.lockedCategories);
    _entries.clear();
    _editMode = false;
    _editMessage = null;
    _isRevisionLoading = false;
    _validationMessage = null;
    _offTopicMessage = null;
    _transientErrorMessage = null;
    _feedbackController.clear();
  }

  @override
  void dispose() {
    _feedbackController
      ..removeListener(_onFeedbackChanged)
      ..dispose();
    super.dispose();
  }

  int? get _targetAmount =>
      widget.input.customGoalAmount > 0 ? widget.input.customGoalAmount : null;

  bool get _hasTarget =>
      widget.input.primaryGoal == PrimaryFinancialGoal.specificTarget &&
      widget.input.customGoalAmount > 0;

  List<String> get _categoryKeys {
    final keys = <String>[];
    for (final key in _currentOption.categoryBudgets.keys) {
      final trimmed = key.trim();
      if (trimmed.isEmpty) continue;
      if (keys.any(
        (existing) =>
            normalizePlannerCategoryKey(existing) ==
            normalizePlannerCategoryKey(trimmed),
      )) {
        continue;
      }
      keys.add(trimmed);
    }
    if (!keys.any(
      (key) =>
          normalizePlannerCategoryKey(key) ==
          normalizePlannerCategoryKey(PlanRebalancer.savingCategory),
    )) {
      keys.add(PlanRebalancer.savingCategory);
    }
    return keys;
  }

  bool _isLockedCategory(String category) {
    final target = normalizePlannerCategoryKey(category);
    return _locked.any(
      (entry) => normalizePlannerCategoryKey(entry) == target,
    );
  }

  bool get _hasManualChanges {
    final currentAmounts = PlanRebalancer.amountsFromOption(_currentOption);
    final suggestedAmounts = PlanRebalancer.amountsFromOption(_suggestedOption);
    if (currentAmounts.length != suggestedAmounts.length) return true;
    for (final entry in currentAmounts.entries) {
      if (suggestedAmounts[entry.key] != entry.value) return true;
    }
    final currentLocked = _locked.map(normalizePlannerCategoryKey).toSet();
    final suggestedLocked =
        _suggestedOption.lockedCategories
            .map(normalizePlannerCategoryKey)
            .toSet();
    return !setEquals(currentLocked, suggestedLocked);
  }

  bool get _showResetButton =>
      _hasManualChanges || _entries.isNotEmpty;

  int get _turnNumber => math.min(_entries.length + 1, 3);

  bool get _atRevisionLimit => _entries.length >= 3;

  PlannerRevisionDiff? _activeDiff() {
    if (_entries.isEmpty) return null;
    final last = _entries.last;
    return PlannerRevisionDiffEngine.compare(
      input: widget.input,
      before: last.beforeOption,
      after: _currentOption,
      diagnosis: widget.diagnosis,
      respectedLockedCategories: last.respectedLockedCategories,
    );
  }

  void _onFeedbackChanged() {
    if (!mounted) return;
    setState(() {
      _validationMessage = null;
      _offTopicMessage = null;
      _transientErrorMessage = null;
    });
  }

  void _emitOption(String previousId) {
    widget.onOptionChanged(previousId, _currentOption, _suggestedOption);
  }

  void _applyRebalance(
    PlanRebalanceResult result, {
    required String previousId,
  }) {
    final base = _currentOption.copyWith(
      fixedAmount: widget.diagnosis.totalFixedObligations,
    );
    final updated = PlanRebalancer.applyToOption(
      base: base,
      result: result,
      input: widget.input,
    );
    setState(() {
      _currentOption = updated;
      _locked = Set<String>.from(updated.lockedCategories);
      _editMessage = result.message;
    });
    _emitOption(previousId);
  }

  void _onCategoryRequested(String category, int requested) {
    if (_isLockedCategory(category)) return;
    final previousId = _currentOption.id;
    final allocatable = PlanRebalancer.allocatableIncomeFor(_currentOption);
    final result = PlanRebalancer.rebalance(
      allocatableIncome: allocatable,
      amounts: PlanRebalancer.amountsFromOption(_currentOption),
      lockedCategories: _locked,
      changedCategory: category,
      requestedAmount: math.max(0, requested),
      targetAmount: _targetAmount,
      emergencyFundGap: widget.diagnosis.emergencyFundGap,
    );
    _applyRebalance(result, previousId: previousId);
  }

  void _onSliderChanged(String category, double fraction) {
    if (_isLockedCategory(category)) return;
    final allocatable = PlanRebalancer.allocatableIncomeFor(_currentOption);
    if (allocatable <= 0) return;
    final safeFraction = fraction.isFinite ? fraction.clamp(0.0, 1.0) : 0.0;
    _onCategoryRequested(
      category,
      (allocatable * safeFraction).round(),
    );
  }

  void _stepCategory(String category, int delta) {
    if (_isLockedCategory(category)) return;
    final amounts = PlanRebalancer.amountsFromOption(_currentOption);
    final current = amounts[category] ?? 0;
    _onCategoryRequested(category, current + delta);
  }

  void _toggleLock(String category) {
    if (_isRevisionLoading) return;
    final previousId = _currentOption.id;
    final target = normalizePlannerCategoryKey(category);
    final nextLocked = Set<String>.from(_locked);
    final existing =
        nextLocked
            .where(
              (entry) => normalizePlannerCategoryKey(entry) == target,
            )
            .toList(growable: false);
    if (existing.isNotEmpty) {
      nextLocked.removeWhere(
        (entry) => normalizePlannerCategoryKey(entry) == target,
      );
    } else {
      nextLocked.add(category.trim());
    }
    final allocatable = PlanRebalancer.allocatableIncomeFor(_currentOption);
    final result = PlanRebalancer.fromAmounts(
      allocatableIncome: allocatable,
      amounts: PlanRebalancer.amountsFromOption(_currentOption),
      lockedCategories: nextLocked,
      targetAmount: _targetAmount,
      emergencyFundGap: widget.diagnosis.emergencyFundGap,
    );
    final base = _currentOption.copyWith(
      fixedAmount: widget.diagnosis.totalFixedObligations,
    );
    final updated = PlanRebalancer.applyToOption(
      base: base,
      result: result,
      input: widget.input,
    );
    setState(() {
      _currentOption = updated;
      _locked = Set<String>.from(updated.lockedCategories);
      _editMessage = null;
    });
    _emitOption(previousId);
  }

  void _resetToSuggested() {
    if (_isRevisionLoading) return;
    final previousId = _currentOption.id;
    setState(() {
      _currentOption = _suggestedOption;
      _locked = Set<String>.from(_suggestedOption.lockedCategories);
      _editMessage = null;
      _editMode = false;
    });
    _emitOption(previousId);
  }

  void _applyInspiration(String text) {
    if (_isRevisionLoading || _atRevisionLimit) return;
    final current = _feedbackController.text.trim();
    if (current.toLowerCase().contains(text.toLowerCase())) return;
    final combined = current.isEmpty ? text : '$current · $text';
    final sanitized = PlannerRevisionFeedbackGuard.sanitize(combined);
    _feedbackController.value = TextEditingValue(
      text: sanitized,
      selection: TextSelection.collapsed(offset: sanitized.length),
    );
  }

  Future<void> _submitRevision() async {
    if (_isRevisionLoading || _atRevisionLimit) return;
    final raw = _feedbackController.text;
    final validation = PlannerRevisionFeedbackGuard.validate(raw);
    if (validation != null) {
      setState(() {
        _validationMessage = validation;
        _offTopicMessage = null;
        _transientErrorMessage = null;
      });
      return;
    }
    final feedback = PlannerRevisionFeedbackGuard.sanitize(raw);
    final planner = widget.planner;
    if (planner == null) {
      setState(() {
        _validationMessage = null;
        _offTopicMessage = null;
        _transientErrorMessage =
            'Layanan sanggahan AI belum tersedia. Coba lagi sebentar.';
      });
      return;
    }
    final mode = activeAiChatMode(context);
    final currentBefore = _currentOption;
    final suggestedBefore = _suggestedOption;
    final currentForRequest = currentBefore.copyWith(
      lockedCategories: Set<String>.unmodifiable(_locked),
    );
    final history =
        _entries
            .map(
              (entry) => PlannerRevisionTurn(
                feedback: entry.feedback,
                summary: entry.explanation.acknowledgedFeedback,
              ),
            )
            .toList(growable: false);
    setState(() {
      _isRevisionLoading = true;
      _validationMessage = null;
      _offTopicMessage = null;
      _transientErrorMessage = null;
    });
    try {
      final result = await planner.revisePlan(
        input: widget.input,
        diagnosis: widget.diagnosis,
        currentOption: currentForRequest,
        userFeedback: feedback,
        revisionHistory: List<PlannerRevisionTurn>.unmodifiable(history),
        mode: mode,
      );
      if (!mounted) return;
      final hydrated = PlannerRevisionDiffEngine.hydrateRevision(
        input: widget.input,
        diagnosis: widget.diagnosis,
        current: currentForRequest,
        draft: result.revisedOption,
        lockedCategories: _locked,
      );
      final respected = Set<String>.unmodifiable(<String>{
        ...result.respectedLockedCategories,
        ..._locked,
      });
      final entry = _RevisionEntry(
        beforeOption: currentBefore,
        beforeSuggestedOption: suggestedBefore,
        explanation: result.revisionExplanation,
        respectedLockedCategories: respected,
        feedback: feedback,
      );
      final previousId = _currentOption.id;
      setState(() {
        _isRevisionLoading = false;
        _entries.add(entry);
        _currentOption = hydrated;
        _suggestedOption = hydrated;
        _locked = Set<String>.from(hydrated.lockedCategories);
        _editMessage = null;
        _validationMessage = null;
        _offTopicMessage = null;
        _transientErrorMessage = null;
      });
      _feedbackController.clear();
      _emitOption(previousId);
    } on PlannerOffTopicFeedbackException catch (error) {
      if (!mounted) return;
      final message = error.message.trim();
      setState(() {
        _isRevisionLoading = false;
        _offTopicMessage =
            message.isEmpty
                ? PlannerOffTopicFeedbackException.defaultMessage
                : message;
        _transientErrorMessage = null;
      });
    } on PlannerRevisionException catch (error) {
      if (!mounted) return;
      final message = error.message.trim();
      setState(() {
        _isRevisionLoading = false;
        _transientErrorMessage =
            message.isEmpty
                ? 'Layanan AI sedang bermasalah. Coba lagi sebentar.'
                : message;
        _offTopicMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isRevisionLoading = false;
        _transientErrorMessage =
            'Gagal memproses sanggahan. Coba lagi sebentar.';
        _offTopicMessage = null;
      });
    }
  }

  void _undoLastRevision() {
    if (_entries.isEmpty || _isRevisionLoading) return;
    final previousId = _currentOption.id;
    final removed = _entries.removeLast();
    setState(() {
      _currentOption = removed.beforeOption;
      _suggestedOption = removed.beforeSuggestedOption;
      _locked = Set<String>.from(_currentOption.lockedCategories);
      _editMessage = null;
      _validationMessage = null;
      _offTopicMessage = null;
      _transientErrorMessage = null;
    });
    _feedbackController.clear();
    _emitOption(previousId);
  }

  int _remainingPeriodDays(BuildContext context) {
    var startDay = 1;
    try {
      startDay =
          Provider.of<SettingsProvider>(context, listen: false).periodStartDay;
    } on ProviderNotFoundException {
      startDay = 1;
    }
    final now = DateTime.now();
    final end = PeriodHelper.getPeriodEnd(startDay, now: now);
    final today = DateTime(now.year, now.month, now.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final diff = endDay.difference(today).inDays + 1;
    return diff.clamp(1, 31);
  }

  String _etaLabel(int? months, {String? emptyLabel}) {
    if (months == null) return emptyLabel ?? 'Belum tercapai';
    if (months <= 0) return 'Tercapai';
    return '$months bulan';
  }

  int? _etaMonths(int? target, int saving) {
    if (target == null || target <= 0) return null;
    if (saving <= 0) return null;
    return (target / saving).ceil();
  }

  String _deltaRupiah(int delta, NumberFormat currency) {
    final sign = delta > 0 ? '+' : '-';
    return '$sign${currency.format(delta.abs())}';
  }

  String _deltaMonths(int delta) {
    if (delta == 0) return 'Tetap';
    if (delta < 0) return 'Lebih cepat ${delta.abs()} bln';
    return 'Lebih lambat $delta bln';
  }

  String _targetPaceLabel(int delta) {
    if (delta == 0) return 'Sesuai target';
    if (delta < 0) return 'Lebih cepat ${delta.abs()} bln';
    return 'Lebih lambat $delta bln';
  }

  String _categoryLabel(String category) {
    return normalizePlannerCategoryKey(category) ==
            normalizePlannerCategoryKey(PlanRebalancer.savingCategory)
        ? 'Tabungan'
        : category;
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final option = _currentOption;
    final diff = _activeDiff();
    final lastEntry = _entries.isEmpty ? null : _entries.last;
    final totalSpending = option.variableAmount + option.lifestyleAmount;
    final allocatable = PlanRebalancer.allocatableIncomeFor(option);
    final remainingDays = _remainingPeriodDays(context);
    final effectiveIncome = widget.diagnosis.effectiveBaseIncome;
    final fixedPercent =
        effectiveIncome > 0
            ? ((option.fixedAmount / effectiveIncome) * 100).round()
            : 0;
    final savingPercent = (option.savingsRate * 100).round();
    final fixedStep = math.max(10000, (allocatable * 0.01).round());

    return GlassCard(
      key: const Key('planner_detail_card'),
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(option),
          const SizedBox(height: 10),
          PlannerAllocationBar(
            fixedAmount: option.fixedAmount,
            spendingAmount: totalSpending,
            savingAmount: option.savingAmount,
            showLegend: true,
          ),
          if (option.rationale.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              option.rationale,
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12.5,
                height: 18 / 12.5,
              ),
            ),
          ],
          if (option.framework != null && !option.framework!.isEmpty) ...[
            const SizedBox(height: 12),
            _buildFramework(option.framework!),
          ],
          const SizedBox(height: 14),
          _buildMetrics(
            context: context,
            option: option,
            diff: diff,
            currency: currency,
            remainingDays: remainingDays,
            fixedPercent: fixedPercent,
            savingPercent: savingPercent,
          ),
          if (option.tradeOff.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildTradeOff(option.tradeOff),
          ],
          if (option.actionSteps.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildActionSteps(option.actionSteps),
          ],
          const SizedBox(height: 14),
          _buildCategorySection(
            context: context,
            option: option,
            diff: diff,
            currency: currency,
            allocatable: allocatable,
            step: fixedStep,
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: AppTheme.trackNeutral.withValues(alpha: 0.75),
          ),
          const SizedBox(height: 14),
          _buildRevisionSection(
            context: context,
            currency: currency,
            diff: diff,
            lastEntry: lastEntry,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(FinancialPlanOption option) {
    final framework = option.framework;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Detail ${option.name}',
          key: const Key('planner_detail_title'),
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (framework != null && framework.name.trim().isNotEmpty)
          Container(
            key: const Key('planner_detail_framework_badge'),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.emeraldTint,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Rujukan: ${framework.name}',
              style: const TextStyle(
                color: AppTheme.emeraldPositive,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (option.tagline.trim().isNotEmpty)
          Text(
            option.tagline,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
      ],
    );
  }

  Widget _buildFramework(PlanFrameworkReference framework) {
    return Container(
      key: const Key('planner_framework_card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Kenapa seperti ini?',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (framework.name.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.emeraldTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    framework.name,
                    style: const TextStyle(
                      color: AppTheme.emeraldPositive,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (framework.basis.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              framework.basis,
              key: const Key('planner_framework_basis'),
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
          ],
          if (framework.whyItFits.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Cocok untukmu: ${framework.whyItFits}',
              key: const Key('planner_framework_why'),
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 12,
                height: 17 / 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetrics({
    required BuildContext context,
    required FinancialPlanOption option,
    required PlannerRevisionDiff? diff,
    required NumberFormat currency,
    required int remainingDays,
    required int fixedPercent,
    required int savingPercent,
  }) {
    final targetEta =
        option.customGoalEtaMonths ??
        _etaMonths(_targetAmount, option.savingAmount);
    final emergencyEta =
        option.emergencyFundEtaMonths ??
        _etaMonths(widget.diagnosis.emergencyFundGap, option.savingAmount);
    final targetMonths = widget.input.customGoalMonths;
    final targetPaceDelta =
        targetEta != null && targetMonths > 0 ? targetEta - targetMonths : null;

    final tiles = <Widget>[
      _MetricTile(
        key: const Key('planner_metric_daily'),
        label: 'Jatah Hari Ini',
        value: '${currency.format(option.dailyAllowance)}/hari',
        subtitle: 'Sisa $remainingDays hari periode ini',
        deltaText:
            diff != null && diff.deltaDailyAllowance != 0
                ? _deltaRupiah(diff.deltaDailyAllowance, currency)
                : null,
        deltaKey: const Key('planner_metric_daily_delta'),
      ),
      _MetricTile(
        key: const Key('planner_metric_saving'),
        label: 'Tabungan/Bulan',
        value: '${currency.format(option.savingAmount)}/bln',
        subtitle: '$savingPercent% pemasukan',
        deltaText:
            diff != null && diff.deltaSavingAmount != 0
                ? _deltaRupiah(diff.deltaSavingAmount, currency)
                : null,
        deltaKey: const Key('planner_metric_saving_delta'),
      ),
      _MetricTile(
        key: const Key('planner_metric_fixed'),
        label: 'Kewajiban Tetap',
        value: currency.format(option.fixedAmount),
        subtitle: '$fixedPercent% pemasukan',
      ),
      if (_hasTarget)
        _MetricTile(
          key: const Key('planner_metric_target'),
          label: 'Estimasi Target Impian',
          value: _etaLabel(targetEta),
          subtitle:
              diff?.beforeTargetMonths != null &&
                      diff?.afterTargetMonths != null
                  ? 'Sebelumnya ${_etaLabel(diff!.beforeTargetMonths)}'
                  : targetMonths > 0 && targetPaceDelta != null
                  ? 'Target ${widget.input.customGoalName} ($targetMonths bln)'
                      ' · ${_targetPaceLabel(targetPaceDelta)}'
                  : 'Target ${widget.input.customGoalName}',
          deltaText:
              diff?.deltaTargetMonths != null &&
                      diff!.deltaTargetMonths != 0
                  ? _deltaMonths(diff.deltaTargetMonths!)
                  : null,
          deltaKey: const Key('planner_metric_target_delta'),
        )
      else
        _MetricTile(
          key: const Key('planner_metric_target'),
          label: 'Proyeksi Tabungan',
          value: '${currency.format(option.savingAmount)}/bln',
          subtitle:
              widget.diagnosis.emergencyFundGap > 0
                  ? 'Dana darurat ${_etaLabel(emergencyEta)}'
                  : 'Dana darurat tercapai',
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 330 ||
            MediaQuery.textScalerOf(context).scale(12) > 18;
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                tiles[i],
              ],
            ],
          );
        }
        final tileWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final tile in tiles)
              SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
    );
  }

  Widget _buildTradeOff(String tradeOff) {
    return Container(
      key: const Key('planner_tradeoff_box'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.amberTint.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.amberWarning.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Trade-Off Utama',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tradeOff,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSteps(List<String> steps) {
    return Column(
      key: const Key('planner_action_steps'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Langkah Aksi',
          style: TextStyle(
            color: AppTheme.deepInk,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}.',
                  style: const TextStyle(
                    color: AppTheme.emeraldPositive,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    steps[i],
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12.5,
                      height: 17 / 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCategorySection({
    required BuildContext context,
    required FinancialPlanOption option,
    required PlannerRevisionDiff? diff,
    required NumberFormat currency,
    required int allocatable,
    required int step,
  }) {
    final categories = _categoryKeys;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Rincian Pos Kategori',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_showResetButton)
                  TextButton(
                    key: const Key('planner_inline_reset_button'),
                    onPressed: _isRevisionLoading ? null : _resetToSuggested,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.electricCobalt,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Reset ke Saran AI',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                TextButton(
                  key: const Key('planner_inline_edit_toggle'),
                  onPressed:
                      () => setState(() {
                        _editMode = !_editMode;
                        _editMessage = null;
                      }),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.deepInk,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    _editMode ? 'Selesai' : 'Atur Porsi',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_editMode)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Geser porsi atau gunakan tombol +/-. Pos yang dikunci tidak '
              'ikut berubah; sisanya menyesuaikan otomatis.',
              style: TextStyle(
                color: AppTheme.slateText,
                fontSize: 11.5,
                height: 16 / 11.5,
              ),
            ),
          ),
        if (_editMessage != null) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _InlineInfoBox(
              key: const Key('planner_inline_edit_message'),
              message: _editMessage!,
              tone: _InlineBoxTone.warning,
            ),
          ),
        ],
        for (var i = 0; i < categories.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildCategoryRow(
            category: categories[i],
            option: option,
            diff: diff,
            currency: currency,
            allocatable: allocatable,
            step: step,
          ),
        ],
      ],
    );
  }

  Widget _buildCategoryRow({
    required String category,
    required FinancialPlanOption option,
    required PlannerRevisionDiff? diff,
    required NumberFormat currency,
    required int allocatable,
    required int step,
  }) {
    final isSaving =
        normalizePlannerCategoryKey(category) ==
        normalizePlannerCategoryKey(PlanRebalancer.savingCategory);
    final amount =
        isSaving ? option.savingAmount : (option.categoryBudgets[category] ?? 0);
    final style = Constants.getCategoryStyle(category);
    final ratio = allocatable > 0 ? (amount / allocatable).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).round();
    final locked = _isLockedCategory(category);
    final rationale = option.rationaleForCategory(category);
    final delta = diff?.categoryFor(category)?.deltaAmount ?? 0;
    final deltaData = diff?.categoryFor(category);
    final showLockedBadge = deltaData?.isLocked == true && locked;

    return Container(
      key: Key('planner_category_row_${_categoryLabel(category)}'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              locked
                  ? AppTheme.emeraldPositive.withValues(alpha: 0.32)
                  : AppTheme.trackNeutral,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: style.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: HugeIcon(
                    icon: style.hugeIcon,
                    color: style.color,
                    size: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _categoryLabel(category),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          currency.format(amount),
                          style: const TextStyle(
                            color: AppTheme.deepInk,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        Text(
                          '$percent%',
                          style: const TextStyle(
                            color: AppTheme.slateText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        if (delta != 0)
                          Container(
                            key: Key(
                              'planner_category_delta_${_categoryLabel(category)}',
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  delta > 0
                                      ? AppTheme.emeraldTint
                                      : AppTheme.trackNeutral,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _deltaRupiah(delta, currency),
                              style: TextStyle(
                                color:
                                    delta > 0
                                        ? AppTheme.emeraldPositive
                                        : AppTheme.slateText,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        if (showLockedBadge)
                          Container(
                            key: Key(
                              'planner_category_locked_badge_${_categoryLabel(category)}',
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.emeraldTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Terjaga',
                              style: TextStyle(
                                color: AppTheme.emeraldPositive,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('planner_lock_$category'),
                tooltip:
                    locked
                        ? 'Buka kunci pos ${_categoryLabel(category)}'
                        : 'Kunci pos ${_categoryLabel(category)}',
                onPressed:
                    _isRevisionLoading ? null : () => _toggleLock(category),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
                iconSize: 18,
                icon: Icon(
                  locked ? Icons.lock : Icons.lock_outline,
                  color:
                      locked
                          ? AppTheme.emeraldPositive
                          : AppTheme.slateText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 4,
              color: AppTheme.trackNeutral,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio,
                heightFactor: 1,
                child: Container(color: style.color),
              ),
            ),
          ),
          if (_editMode) ...[
            const SizedBox(height: 6),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Row(
                children: [
                  IconButton(
                    key: Key('planner_inline_minus_${_categoryLabel(category)}'),
                    tooltip: 'Kurangi ${_categoryLabel(category)}',
                    onPressed:
                        locked || _isRevisionLoading
                            ? null
                            : () => _stepCategory(category, -step),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: const Icon(Icons.remove, size: 18),
                  ),
                  Expanded(
                    child: Slider(
                      key: Key(
                        'planner_inline_slider_${_categoryLabel(category)}',
                      ),
                      value: ratio,
                      onChanged:
                          locked || _isRevisionLoading || allocatable <= 0
                              ? null
                              : (value) => _onSliderChanged(category, value),
                    ),
                  ),
                  IconButton(
                    key: Key('planner_inline_plus_${_categoryLabel(category)}'),
                    tooltip: 'Tambah ${_categoryLabel(category)}',
                    onPressed:
                        locked || _isRevisionLoading
                            ? null
                            : () => _stepCategory(category, step),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                  ),
                ],
              ),
            ),
          ],
          if (rationale != null && rationale.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              rationale,
              key: Key(
                'planner_category_rationale_${_categoryLabel(category)}',
              ),
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 11.5,
                height: 16 / 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRevisionSection({
    required BuildContext context,
    required NumberFormat currency,
    required PlannerRevisionDiff? diff,
    required _RevisionEntry? lastEntry,
  }) {
    final charCount = _feedbackController.text.length;
    final lockedList =
        _categoryKeys.where(_isLockedCategory).map(_categoryLabel).toList();
    final explanation = lastEntry?.explanation;
    return Column(
      key: const Key('planner_inline_revision_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Diskusi & Sanggah AI',
              key: Key('planner_inline_revision_title'),
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Putaran $_turnNumber/3',
              key: const Key('planner_revision_turn_indicator'),
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Kurang pas? Sanggah & sesuaikan dengan AI. Nominal Rupiah tetap '
          'dihitung presisi di perangkatmu.',
          style: TextStyle(
            color: AppTheme.slateText,
            fontSize: 12,
            height: 17 / 12,
          ),
        ),
        if (lockedList.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                key: const Key('planner_inline_locked_chip'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.emeraldTint,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppTheme.emeraldPositive.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock,
                      size: 13,
                      color: AppTheme.emeraldPositive,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Terkunci: ${lockedList.join(', ')}',
                        style: const TextStyle(
                          color: AppTheme.emeraldPositive,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        const Text(
          'Ide cepat',
          style: TextStyle(
            color: AppTheme.deepInk,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < _inspirations.length; i++)
              _InspirationChip(
                key: Key('planner_revision_inspiration_$i'),
                label: _inspirations[i],
                enabled: !_isRevisionLoading && !_atRevisionLimit,
                onTap: () => _applyInspiration(_inspirations[i]),
              ),
          ],
        ),
        if (lastEntry != null) ...[
          const SizedBox(height: 10),
          _buildRevisionBanner(
            entry: lastEntry,
            currency: currency,
            diff: diff,
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Sanggahan untuk AI',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '$charCount/${PlannerRevisionFeedbackGuard.maxLength}',
              key: const Key('planner_revision_counter'),
              style: TextStyle(
                color:
                    charCount > PlannerRevisionFeedbackGuard.maxLength
                        ? AppTheme.redDanger
                        : AppTheme.slateText,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('planner_revision_input'),
          controller: _feedbackController,
          readOnly: _isRevisionLoading || _atRevisionLimit,
          minLines: 3,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 13,
            height: 18 / 13,
          ),
          decoration: InputDecoration(
            hintText:
                'Contoh: pos makan terlalu mepet, kurangi hiburan untuk '
                'tambah tabungan.',
            hintStyle: const TextStyle(
              color: AppTheme.mutedText,
              fontSize: 12.5,
            ),
            filled: true,
            fillColor: AppTheme.white,
            contentPadding: const EdgeInsets.all(12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppTheme.trackNeutral),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppTheme.electricCobalt,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Minimal 3 karakter dan maksimal 500 karakter. Sanggahan di luar '
          'topik keuangan tidak akan memotong kuota.',
          style: TextStyle(
            color: AppTheme.slateText,
            fontSize: 11.5,
            height: 16 / 11.5,
          ),
        ),
        if (_validationMessage != null) ...[
          const SizedBox(height: 8),
          _InlineInfoBox(
            key: const Key('planner_revision_validation_error'),
            message: _validationMessage!,
            tone: _InlineBoxTone.warning,
          ),
        ],
        if (_offTopicMessage != null) ...[
          const SizedBox(height: 8),
          _InlineInfoBox(
            key: const Key('planner_revision_off_topic_banner'),
            message: _offTopicMessage!,
            tone: _InlineBoxTone.info,
          ),
        ],
        if (_transientErrorMessage != null) ...[
          const SizedBox(height: 8),
          _InlineErrorBox(
            key: const Key('planner_revision_error_banner'),
            message: _transientErrorMessage!,
            onRetry: _isRevisionLoading ? null : _submitRevision,
          ),
        ],
        if (_atRevisionLimit) ...[
          const SizedBox(height: 8),
          const _InlineInfoBox(
            key: Key('planner_revision_turn_limit'),
            message:
                'Batas 3 putaran sanggahan sesi ini tercapai. Kamu tetap bisa '
                'Urungkan Revisi, Atur Porsi manual, atau langsung Terapkan '
                'Rencana Ini.',
            tone: _InlineBoxTone.info,
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('planner_revision_submit_button'),
          onPressed:
              _isRevisionLoading || _atRevisionLimit
                  ? null
                  : _submitRevision,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.deepInk,
            foregroundColor: AppTheme.white,
            disabledBackgroundColor: AppTheme.deepInk.withValues(alpha: 0.45),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
          ),
          child:
              _isRevisionLoading
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.white,
                    ),
                  )
                  : const Text(
                    'Kirim Sanggahan',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
        ),
        if (explanation != null && lastEntry != null) ...[
          const SizedBox(height: 4),
          Text(
            'Revisi terakhir diterapkan ke kartu di atas. Kamu bisa meminta '
            'revisi lanjutan atau urungkan dari banner.',
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 11,
              height: 15 / 11,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRevisionBanner({
    required _RevisionEntry entry,
    required NumberFormat currency,
    required PlannerRevisionDiff? diff,
  }) {
    final explanation = entry.explanation;
    return Container(
      key: const Key('planner_revision_result'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: Column(
        key: const Key('planner_inline_revision_banner'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Ringkasan Revisi AI',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextButton(
                key: const Key('planner_revision_undo_button'),
                onPressed: _isRevisionLoading ? null : _undoLastRevision,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.slateText,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Urungkan Revisi',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (explanation.acknowledgedFeedback.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              explanation.acknowledgedFeedback,
              key: const Key('planner_revision_ack'),
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
          ],
          if (explanation.changesMade.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Perubahan yang dilakukan',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < explanation.changesMade.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 14,
                        color: AppTheme.emeraldPositive,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        explanation.changesMade[i],
                        key: Key('planner_revision_change_$i'),
                        style: const TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 12,
                          height: 17 / 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (explanation.tradeOffImpact.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              key: const Key('planner_revision_tradeoff'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.amberTint.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.amberWarning.withValues(alpha: 0.28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dampak trade-off',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    explanation.tradeOffImpact,
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12,
                      height: 17 / 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (explanation.constraintNote != null &&
              explanation.constraintNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              key: const Key('planner_revision_constraint_note'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.amberTint.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.amberWarning.withValues(alpha: 0.32),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.info_outline,
                      size: 15,
                      color: AppTheme.amberWarning,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      explanation.constraintNote!,
                      style: const TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12,
                        height: 17 / 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (diff != null &&
              (diff.beforeDailyAllowance != diff.afterDailyAllowance ||
                  diff.beforeTargetMonths != diff.afterTargetMonths)) ...[
            const SizedBox(height: 8),
            Container(
              key: const Key('planner_revision_comparison'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.slateText.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jatah Hari Ini: ${currency.format(diff.beforeDailyAllowance)} '
                    '→ ${currency.format(diff.afterDailyAllowance)}',
                    key: const Key('planner_revision_daily_comparison'),
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  if (diff.beforeTargetMonths != null &&
                      diff.afterTargetMonths != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Target Impian: ${_etaLabel(diff.beforeTargetMonths)} '
                      '→ ${_etaLabel(diff.afterTargetMonths)}',
                      key: const Key('planner_revision_target_comparison'),
                      style: const TextStyle(
                        color: AppTheme.slateText,
                        fontSize: 11.5,
                        height: 16 / 11.5,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.subtitle,
    this.deltaText,
    this.deltaKey,
  });

  final String label;
  final String value;
  final String subtitle;
  final String? deltaText;
  final Key? deltaKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 11,
              height: 15 / 11,
            ),
          ),
          if (deltaText != null) ...[
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.emeraldTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                deltaText!,
                key: deltaKey,
                style: const TextStyle(
                  color: AppTheme.emeraldPositive,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InspirationChip extends StatelessWidget {
  const _InspirationChip({
    super.key,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color:
                enabled
                    ? AppTheme.trackNeutral
                    : AppTheme.trackNeutral.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: enabled ? AppTheme.deepInk : AppTheme.mutedText,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

enum _InlineBoxTone { warning, info }

class _InlineInfoBox extends StatelessWidget {
  const _InlineInfoBox({
    super.key,
    required this.message,
    required this.tone,
  });

  final String message;
  final _InlineBoxTone tone;

  @override
  Widget build(BuildContext context) {
    final isWarning = tone == _InlineBoxTone.warning;
    final color = isWarning ? AppTheme.amberWarning : AppTheme.electricCobalt;
    final background = isWarning ? AppTheme.amberTint : AppTheme.cobaltTint;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.info_outline, size: 15, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 12,
                height: 17 / 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorBox extends StatelessWidget {
  const _InlineErrorBox({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.redTint.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.redDanger.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.error_outline,
                  size: 15,
                  color: AppTheme.redDanger,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 12,
                    height: 17 / 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: const Key('planner_revision_retry_button'),
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepInk,
                side: const BorderSide(color: AppTheme.trackNeutral),
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Coba Lagi',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
