import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';

import 'planner_ui_parts.dart';

/// Hasil editor porsi manual untuk diterapkan ke hasil atau activePlan.
class PlanAllocationEditResult {
  const PlanAllocationEditResult({
    required this.option,
    required this.input,
    required this.diagnosis,
    required this.rebalance,
  });

  final FinancialPlanOption option;
  final FinancialPlanCoreInput input;
  final FinancialDiagnosis diagnosis;
  final PlanRebalanceResult rebalance;
}

Future<PlanAllocationEditResult?> showPlanAllocationEditorSheet(
  BuildContext context, {
  required FinancialPlanOption option,
  required FinancialPlanCoreInput input,
  required FinancialDiagnosis diagnosis,
  bool allowIncomeEdit = false,
  bool showComparison = false,
  String? title,
  String? saveLabel,
}) {
  return AppGlassSheet.show<PlanAllocationEditResult>(
    context,
    builder:
        (_) => AppGlassSheet(
          child: PlanAllocationEditorSheet(
            option: option,
            input: input,
            diagnosis: diagnosis,
            allowIncomeEdit: allowIncomeEdit,
            showComparison: showComparison,
            title: title,
            saveLabel: saveLabel,
          ),
        ),
  );
}

class PlanAllocationEditorSheet extends StatefulWidget {
  const PlanAllocationEditorSheet({
    super.key,
    required this.option,
    required this.input,
    required this.diagnosis,
    this.allowIncomeEdit = false,
    this.showComparison = false,
    this.title,
    this.saveLabel,
  });

  final FinancialPlanOption option;
  final FinancialPlanCoreInput input;
  final FinancialDiagnosis diagnosis;
  final bool allowIncomeEdit;
  final bool showComparison;
  final String? title;
  final String? saveLabel;

  @override
  State<PlanAllocationEditorSheet> createState() =>
      _PlanAllocationEditorSheetState();
}

class _PlanAllocationEditorSheetState extends State<PlanAllocationEditorSheet> {
  late int _fixedObligations;
  late int _monthlyIncome;
  late int _allocatableIncome;
  late FinancialPlanCoreInput _input;
  late FinancialDiagnosis _diagnosis;
  late Map<String, int> _initialAmounts;
  late Map<String, int> _amounts;
  late Set<String> _initialLocked;
  late Set<String> _locked;
  late PlanRebalanceResult _result;
  late PlanRebalanceResult _beforeResult;

  final Map<String, TextEditingController> _amountControllers =
      <String, TextEditingController>{};
  late final TextEditingController _incomeController;
  String? _feedbackMessage;

  bool get _hasTarget => _input.customGoalAmount > 0;
  int? get _targetAmount => _hasTarget ? _input.customGoalAmount : null;

  @override
  void initState() {
    super.initState();
    _input = widget.input;
    _diagnosis = widget.diagnosis;
    _fixedObligations = widget.diagnosis.totalFixedObligations;
    _initialAmounts = PlanRebalancer.amountsFromOption(widget.option);
    _initialLocked = Set<String>.from(widget.option.lockedCategories);
    _locked = Set<String>.from(_initialLocked);
    _allocatableIncome = PlanRebalancer.allocatableIncomeFor(widget.option);
    _monthlyIncome = _diagnosis.effectiveBaseIncome;
    _beforeResult = PlanRebalancer.fromAmounts(
      allocatableIncome: _allocatableIncome,
      amounts: _initialAmounts,
      lockedCategories: _initialLocked,
      targetAmount: _targetAmount,
      emergencyFundGap: _diagnosis.emergencyFundGap,
    );
    _result = _beforeResult;
    _amounts = Map<String, int>.from(_result.amounts);
    for (final category in _amounts.keys) {
      _amountControllers[category] = TextEditingController(
        text: RupiahInputFormatter.formatDigits(_amounts[category] ?? 0),
      );
    }
    _incomeController = TextEditingController(
      text: RupiahInputFormatter.formatDigits(_monthlyIncome),
    );
  }

  @override
  void dispose() {
    for (final controller in _amountControllers.values) {
      controller.dispose();
    }
    _incomeController.dispose();
    super.dispose();
  }

  void _syncAmountControllers({String? editingCategory}) {
    for (final entry in _amountControllers.entries) {
      final amount = _amounts[entry.key] ?? 0;
      final formatted = RupiahInputFormatter.formatDigits(amount);
      if (entry.key == editingCategory) {
        final typed = entry.value.text.replaceAll(RegExp(r'[^0-9]'), '');
        final typedAmount = int.tryParse(typed) ?? 0;
        if (typedAmount != amount) {
          entry.value.value = TextEditingValue(
            text: formatted,
            selection: TextSelection.collapsed(offset: formatted.length),
          );
        }
        continue;
      }
      if (entry.value.text != formatted) {
        entry.value.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }

  void _applyRebalanceResult(
    PlanRebalanceResult result, {
    String? editingCategory,
  }) {
    setState(() {
      _result = result;
      _allocatableIncome = result.allocatableIncome;
      _amounts = Map<String, int>.from(result.amounts);
      _feedbackMessage = result.message;
      _syncAmountControllers(editingCategory: editingCategory);
    });
  }

  void _onAmountRequested(String category, int requested) {
    final safeRequested = math.max(0, requested);
    final result = PlanRebalancer.rebalance(
      allocatableIncome: _allocatableIncome,
      amounts: _amounts,
      lockedCategories: _locked,
      changedCategory: category,
      requestedAmount: safeRequested,
      targetAmount: _targetAmount,
      emergencyFundGap: _diagnosis.emergencyFundGap,
    );
    _applyRebalanceResult(result, editingCategory: category);
  }

  void _onTextAmountChanged(String category, String raw) {
    if (_locked.contains(category)) return;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(digits) ?? 0;
    final capped = parsed
        .clamp(0, MoneyAmountValidator.maxAmount.toInt())
        .toInt();
    _onAmountRequested(category, capped);
  }

  void _onSliderChanged(String category, double fraction) {
    if (_locked.contains(category) || _allocatableIncome <= 0) return;
    final safeFraction = fraction.isFinite ? fraction.clamp(0.0, 1.0) : 0.0;
    _onAmountRequested(
      category,
      (_allocatableIncome * safeFraction).round(),
    );
  }

  void _toggleLock(String category) {
    setState(() {
      if (_locked.contains(category)) {
        _locked.remove(category);
      } else {
        _locked.add(category);
      }
      final recomputed = PlanRebalancer.fromAmounts(
        allocatableIncome: _allocatableIncome,
        amounts: _amounts,
        lockedCategories: _locked,
        targetAmount: _targetAmount,
        emergencyFundGap: _diagnosis.emergencyFundGap,
      );
      _result = recomputed;
      _amounts = Map<String, int>.from(recomputed.amounts);
      _feedbackMessage = null;
      _syncAmountControllers();
    });
  }

  void _resetToSuggested() {
    final reset = PlanRebalancer.fromAmounts(
      allocatableIncome: PlanRebalancer.allocatableIncomeFor(widget.option),
      amounts: _initialAmounts,
      lockedCategories: _initialLocked,
      targetAmount: _targetAmount,
      emergencyFundGap: _diagnosis.emergencyFundGap,
    );
    setState(() {
      _locked = Set<String>.from(_initialLocked);
      _allocatableIncome = reset.allocatableIncome;
      _result = reset;
      _amounts = Map<String, int>.from(reset.amounts);
      _feedbackMessage = null;
      _syncAmountControllers();
    });
  }

  void _onIncomeChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(digits) ?? 0;
    final safeIncome = parsed
        .clamp(0, MoneyAmountValidator.maxAmount.toInt())
        .toInt();
    if (safeIncome <= _fixedObligations) {
      setState(() {
        _feedbackMessage =
            'Pemasukan harus lebih besar dari kewajiban tetap '
            '(${Formatters.formatRupiah(_fixedObligations.toDouble())}).';
      });
      return;
    }

    final sideIncome = math.min<int>(_input.sideIncome, safeIncome);
    final primaryIncome = safeIncome - sideIncome;
    final nextInput = _input.copyWith(
      monthlyIncome: primaryIncome,
      minimumMonthlyIncome:
          _input.incomeStability.hasVariableIncome
              ? primaryIncome
              : _input.minimumMonthlyIncome,
      sideIncome: sideIncome,
    );
    final nextDiagnosis = FinancialPlannerEngine.calculateDiagnosis(nextInput);
    if (nextDiagnosis.isDeficit || nextDiagnosis.disposableIncome <= 0) {
      setState(() {
        _feedbackMessage =
            'Pemasukan belum cukup untuk menutup kewajiban tetap.';
      });
      return;
    }

    final nextAllocatable = nextDiagnosis.disposableIncome;
    final result = PlanRebalancer.rebalanceTotal(
      allocatableIncome: nextAllocatable,
      amounts: _amounts,
      lockedCategories: _locked,
      targetAmount: nextInput.customGoalAmount > 0
          ? nextInput.customGoalAmount
          : null,
      emergencyFundGap: nextDiagnosis.emergencyFundGap,
    );
    setState(() {
      _input = nextInput;
      _diagnosis = nextDiagnosis;
      _fixedObligations = nextDiagnosis.totalFixedObligations;
      _allocatableIncome = result.allocatableIncome;
      _monthlyIncome =
          _fixedObligations + result.allocatableIncome;
      _result = result;
      _amounts = Map<String, int>.from(result.amounts);
      _feedbackMessage = result.message;
      _syncAmountControllers();
      if (result.allocatableIncome != nextAllocatable) {
        final formatted = RupiahInputFormatter.formatDigits(_monthlyIncome);
        _incomeController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    });
  }

  void _save() {
    final base = widget.option.copyWith(fixedAmount: _fixedObligations);
    final option = PlanRebalancer.applyToOption(
      base: base,
      result: _result,
      input: _input,
    );
    Navigator.of(context).pop(
      PlanAllocationEditResult(
        option: option,
        input: _input,
        diagnosis: _diagnosis,
        rebalance: _result,
      ),
    );
  }

  String _etaLabel(int? months) {
    if (months == null) return 'Belum tercapai';
    if (months <= 0) return 'Tercapai';
    return '$months bulan';
  }

  @override
  Widget build(BuildContext context) {
    final currency = Formatters.formatRupiah;
    final message =
        _feedbackMessage ?? ( _result.isLimited ? _result.message : null);
    final targetEta = _result.targetEtaMonths;
    final beforeTargetEta = _beforeResult.targetEtaMonths;

    return SingleChildScrollView(
      key: const Key('planner_allocation_editor'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                widget.title ??
                    (widget.allowIncomeEdit
                        ? 'Sesuaikan Rencana'
                        : 'Ubah Porsi Manual'),
                style: const TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              TextButton(
                key: const Key('planner_reset_allocation_button'),
                onPressed: _resetToSuggested,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.electricCobalt,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Reset ke Saran AI',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Geser porsi atau isi nominal. Pos yang dikunci tidak ikut berubah; sisanya menyesuaikan otomatis.',
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
          if (widget.allowIncomeEdit) ...[
            const SizedBox(height: 14),
            const Text(
              'Pemasukan Bulanan Efektif',
              style: TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('planner_income_field'),
              controller: _incomeController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                RupiahInputFormatter(),
              ],
              onChanged: _onIncomeChanged,
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                filled: true,
                fillColor: AppTheme.white.withValues(alpha: 0.85),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.trackNeutral),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppTheme.electricCobalt,
                    width: 1.6,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            key: const Key('planner_editor_preview'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.white.withValues(alpha: 0.84),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.trackNeutral),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PreviewRow(
                  key: const Key('planner_preview_daily'),
                  label: 'Jatah Hari Ini',
                  value: '${currency(_result.dailyAllowance.toDouble())}/hari',
                ),
                const SizedBox(height: 8),
                _PreviewRow(
                  key: const Key('planner_preview_saving'),
                  label: 'Alokasi Tabungan',
                  value: '${currency(_result.savingAmount.toDouble())}/bulan',
                ),
                if (_hasTarget) ...[
                  const SizedBox(height: 8),
                  _PreviewRow(
                    key: const Key('planner_preview_target'),
                    label: 'Estimasi Target Impian',
                    value: _etaLabel(targetEta),
                  ),
                ],
              ],
            ),
          ),
          if (widget.showComparison) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('planner_comparison_card'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cobaltTint.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppTheme.electricCobalt.withValues(alpha: 0.16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Sebelum vs Sesudah',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Jatah Hari Ini: '
                    '${currency(_beforeResult.dailyAllowance.toDouble())} → '
                    '${currency(_result.dailyAllowance.toDouble())}',
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  if (_hasTarget) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Estimasi Target: '
                      '${_etaLabel(beforeTargetEta)} → ${_etaLabel(targetEta)}',
                      style: const TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (message != null && message.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              message,
              key: const Key('planner_rebalance_message'),
              style: const TextStyle(
                color: AppTheme.redDanger,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final category in _amounts.keys) ...[
            _AllocationEditorRow(
              category: category,
              amount: _amounts[category] ?? 0,
              allocatableIncome: _allocatableIncome,
              locked: _locked.contains(category),
              controller: _amountControllers[category]!,
              onToggleLock: () => _toggleLock(category),
              onSliderChanged: (value) => _onSliderChanged(category, value),
              onTextChanged: (value) => _onTextAmountChanged(category, value),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          FilledButton(
            key: const Key('planner_save_allocation_button'),
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.deepInk,
              foregroundColor: AppTheme.white,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            child: Text(
              widget.saveLabel ?? 'Simpan Perubahan',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _AllocationEditorRow extends StatelessWidget {
  const _AllocationEditorRow({
    required this.category,
    required this.amount,
    required this.allocatableIncome,
    required this.locked,
    required this.controller,
    required this.onToggleLock,
    required this.onSliderChanged,
    required this.onTextChanged,
  });

  final String category;
  final int amount;
  final int allocatableIncome;
  final bool locked;
  final TextEditingController controller;
  final VoidCallback onToggleLock;
  final ValueChanged<double> onSliderChanged;
  final ValueChanged<String> onTextChanged;

  @override
  Widget build(BuildContext context) {
    final weight =
        allocatableIncome > 0
            ? (amount / allocatableIncome).clamp(0.0, 1.0)
            : 0.0;
    final displayName =
        category == PlanRebalancer.savingCategory ? 'Tabungan' : category;
    return Container(
      key: Key('planner_allocation_row_$category'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              locked
                  ? AppTheme.electricCobalt.withValues(alpha: 0.34)
                  : AppTheme.trackNeutral,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  displayName,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${(weight * 100).round()}%',
                key: Key('planner_weight_$category'),
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              IconButton(
                key: Key('planner_lock_$category'),
                tooltip: locked ? 'Buka kunci pos' : 'Kunci pos',
                onPressed: onToggleLock,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 38, height: 38),
                icon: Icon(
                  locked ? Icons.lock : Icons.lock_outline,
                  size: 19,
                  color: locked ? AppTheme.electricCobalt : AppTheme.slateText,
                ),
              ),
            ],
          ),
          Slider(
            key: Key('planner_slider_$category'),
            value: weight,
            onChanged: locked ? null : onSliderChanged,
            activeColor: AppTheme.electricCobalt,
            inactiveColor: AppTheme.trackNeutral,
          ),
          TextField(
            key: Key('planner_amount_field_$category'),
            controller: controller,
            enabled: !locked,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              RupiahInputFormatter(),
            ],
            onChanged: onTextChanged,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
            decoration: InputDecoration(
              prefixText: 'Rp ',
              isDense: true,
              filled: true,
              fillColor: AppTheme.scaffoldBg,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.trackNeutral),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppTheme.electricCobalt,
                  width: 1.6,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.trackNeutral),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
