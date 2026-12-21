import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/services/plan_rebalancer.dart';
import 'package:money_tracker/services/plan_revision_diff.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/planner_revision_feedback_guard.dart';
import 'package:provider/provider.dart';

/// Hasil akhir sheet sanggahan untuk diterapkan ke opsi/rencana aktif.
class PlannerRevisionSheetResult {
  const PlannerRevisionSheetResult({
    required this.sourceOptionId,
    required this.revisedOption,
    required this.explanation,
    required this.diff,
    required this.respectedLockedCategories,
    required this.lastTurn,
  });

  final String sourceOptionId;
  final FinancialPlanOption revisedOption;
  final PlannerRevisionExplanation explanation;
  final PlannerRevisionDiff diff;
  final Set<String> respectedLockedCategories;
  final int lastTurn;
}

/// Membaca preferensi mode AI pengguna bila provider chat tersedia.
AiChatMode activeAiChatMode(BuildContext context) {
  try {
    return Provider.of<AiChatProvider>(context, listen: false).mode;
  } on ProviderNotFoundException {
    return AiChatMode.fast;
  }
}

Future<PlannerRevisionSheetResult?> showPlannerRevisionSheet(
  BuildContext context, {
  required FinancialPlanOption option,
  required FinancialPlanCoreInput input,
  required FinancialDiagnosis diagnosis,
  required FinancialPlanProvider planner,
  AiChatMode? mode,
}) {
  final resolvedMode = mode ?? activeAiChatMode(context);
  return AppGlassSheet.show<PlannerRevisionSheetResult>(
    context,
    builder:
        (_) => AppGlassSheet(
          child: PlannerRevisionSheet(
            option: option,
            input: input,
            diagnosis: diagnosis,
            planner: planner,
            mode: resolvedMode,
          ),
        ),
  );
}

/// Sheet input sanggahan, penjelasan AI, dan perbandingan Sebelum vs Sesudah.
class PlannerRevisionSheet extends StatefulWidget {
  const PlannerRevisionSheet({
    super.key,
    required this.option,
    required this.input,
    required this.diagnosis,
    required this.planner,
    this.mode = AiChatMode.fast,
  });

  final FinancialPlanOption option;
  final FinancialPlanCoreInput input;
  final FinancialDiagnosis diagnosis;
  final FinancialPlanProvider planner;
  final AiChatMode mode;

  @override
  State<PlannerRevisionSheet> createState() => _PlannerRevisionSheetState();
}

class _PlannerRevisionSheetState extends State<PlannerRevisionSheet> {
  static const List<String> _inspirations = <String>[
    'Pos makan terlalu mepet',
    'Kurangi hiburan, tambah tabungan',
    'Percepat target impian',
    'Sisihkan lebih untuk dana darurat',
  ];

  late FinancialPlanOption _currentOption;
  late Set<String> _locked;
  late List<String> _categoryKeys;
  late final TextEditingController _controller;
  final List<PlannerRevisionTurn> _history = <PlannerRevisionTurn>[];

  int _turn = 1;
  bool _isLoading = false;
  String? _validationMessage;
  String? _offTopicMessage;
  String? _transientErrorMessage;
  String? _lastFeedback;
  PlannerRevisionResult? _result;
  FinancialPlanOption? _revisedOption;
  PlannerRevisionDiff? _diff;

  @override
  void initState() {
    super.initState();
    _currentOption = widget.option;
    _locked = Set<String>.from(widget.option.lockedCategories);
    _categoryKeys = _collectCategoryKeys(widget.option);
    _controller = TextEditingController()..addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  List<String> _collectCategoryKeys(FinancialPlanOption option) {
    final keys = <String>[];
    for (final key in option.categoryBudgets.keys) {
      final trimmed = key.trim();
      if (trimmed.isNotEmpty &&
          !keys.any(
            (existing) =>
                normalizePlannerCategoryKey(existing) ==
                normalizePlannerCategoryKey(trimmed),
          )) {
        keys.add(trimmed);
      }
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

  void _onTextChanged() {
    if (!mounted) return;
    setState(() {
      _validationMessage = null;
      _offTopicMessage = null;
      _transientErrorMessage = null;
    });
  }

  bool _isLockedCategory(String category) {
    final target = normalizePlannerCategoryKey(category);
    return _locked.any(
      (entry) => normalizePlannerCategoryKey(entry) == target,
    );
  }

  void _toggleLock(String category) {
    if (_isLoading) return;
    setState(() {
      final target = normalizePlannerCategoryKey(category);
      final existing = _locked
          .where((entry) => normalizePlannerCategoryKey(entry) == target)
          .toList(growable: false);
      if (existing.isNotEmpty) {
        for (final entry in existing) {
          _locked.remove(entry);
        }
      } else {
        _locked.add(category);
      }
    });
  }

  void _applyInspiration(String text) {
    if (_isLoading) return;
    final current = _controller.text.trim();
    if (current.toLowerCase().contains(text.toLowerCase())) return;
    final combined =
        current.isEmpty ? text : '$current · $text';
    final sanitized = PlannerRevisionFeedbackGuard.sanitize(combined);
    _controller.value = TextEditingValue(
      text: sanitized,
      selection: TextSelection.collapsed(offset: sanitized.length),
    );
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    final raw = _controller.text;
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
    setState(() {
      _isLoading = true;
      _validationMessage = null;
      _offTopicMessage = null;
      _transientErrorMessage = null;
    });
    final current = _currentOption.copyWith(
      lockedCategories: Set<String>.unmodifiable(_locked),
    );
    try {
      final result = await widget.planner.revisePlan(
        input: widget.input,
        diagnosis: widget.diagnosis,
        currentOption: current,
        userFeedback: feedback,
        revisionHistory: List<PlannerRevisionTurn>.unmodifiable(_history),
        mode: widget.mode,
      );
      if (!mounted) return;
      final hydrated = PlannerRevisionDiffEngine.hydrateRevision(
        input: widget.input,
        diagnosis: widget.diagnosis,
        current: current,
        draft: result.revisedOption,
        lockedCategories: _locked,
      );
      final diff = PlannerRevisionDiffEngine.compare(
        input: widget.input,
        before: widget.option,
        after: hydrated,
        diagnosis: widget.diagnosis,
        respectedLockedCategories: result.respectedLockedCategories,
      );
      setState(() {
        _isLoading = false;
        _result = result;
        _revisedOption = hydrated;
        _diff = diff;
        _lastFeedback = feedback;
      });
    } on PlannerOffTopicFeedbackException catch (error) {
      if (!mounted) return;
      final message = error.message.trim();
      setState(() {
        _isLoading = false;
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
        _isLoading = false;
        _transientErrorMessage =
            message.isEmpty
                ? 'Layanan AI sedang bermasalah. Coba lagi sebentar.'
                : message;
        _offTopicMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _transientErrorMessage =
            'Gagal memproses sanggahan. Coba lagi sebentar.';
        _offTopicMessage = null;
      });
    }
  }

  void _reviseAgain() {
    final result = _result;
    final revised = _revisedOption;
    if (_isLoading || _turn >= 3 || result == null || revised == null) return;
    final feedback = _lastFeedback;
    setState(() {
      if (feedback != null && feedback.trim().isNotEmpty) {
        _history.add(
          PlannerRevisionTurn(
            feedback: feedback,
            summary: result.revisionExplanation.acknowledgedFeedback,
          ),
        );
        if (_history.length > 3) {
          _history.removeAt(0);
        }
      }
      _turn += 1;
      _currentOption = revised;
      _result = null;
      _revisedOption = null;
      _diff = null;
      _validationMessage = null;
      _offTopicMessage = null;
      _transientErrorMessage = null;
      _lastFeedback = null;
    });
    _controller.clear();
  }

  void _applyRevision() {
    final result = _result;
    final revised = _revisedOption;
    final diff = _diff;
    if (result == null || revised == null || diff == null) return;
    Navigator.of(context).pop(
      PlannerRevisionSheetResult(
        sourceOptionId: widget.option.id,
        revisedOption: revised,
        explanation: result.revisionExplanation,
        diff: diff,
        respectedLockedCategories: result.respectedLockedCategories,
        lastTurn: _turn,
      ),
    );
  }

  void _cancel() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final charCount = _controller.text.length;
    return SingleChildScrollView(
      key: const Key('planner_revision_sheet'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_result == null) ...[
            Text(
              'Diskusi / Sanggah AI',
              key: const Key('planner_revision_title'),
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sampaikan keberatan atau penyesuaian rencana. Nominal Rupiah '
              'tetap dihitung ulang secara presisi di perangkatmu.',
              style: TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
            const SizedBox(height: 12),
            _buildInputSection(currency, charCount),
          ] else
            _buildResultSection(currency),
        ],
      ),
    );
  }

  Widget _buildInputSection(NumberFormat currency, int charCount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Pos yang dijaga AI',
          style: TextStyle(
            color: AppTheme.deepInk,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Ketuk chip untuk mengunci atau membuka pos. Pos terkunci tidak '
          'akan diubah AI.',
          style: TextStyle(
            color: AppTheme.slateText,
            fontSize: 11.5,
            height: 16 / 11.5,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final category in _categoryKeys)
              _SelectionChip(
                key: Key('planner_revision_lock_$category'),
                label:
                    category == PlanRebalancer.savingCategory
                        ? 'Tabungan'
                        : category,
                selected: _isLockedCategory(category),
                leading: Icon(
                  _isLockedCategory(category)
                      ? Icons.lock
                      : Icons.lock_outline,
                  size: 14,
                  color:
                      _isLockedCategory(category)
                          ? AppTheme.electricCobalt
                          : AppTheme.slateText,
                ),
                onTap:
                    _isLoading ? null : () => _toggleLock(category),
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Ide cepat',
          style: TextStyle(
            color: AppTheme.deepInk,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < _inspirations.length; i++)
              _SelectionChip(
                key: Key('planner_revision_inspiration_$i'),
                label: _inspirations[i],
                selected: false,
                onTap:
                    _isLoading
                        ? null
                        : () => _applyInspiration(_inspirations[i]),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Putaran $_turn/3',
              key: const Key('planner_revision_turn_indicator'),
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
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
          controller: _controller,
          readOnly: _isLoading,
          minLines: 3,
          maxLines: 5,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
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
            fillColor: AppTheme.white.withValues(alpha: 0.82),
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
          _FeedbackBanner(
            key: const Key('planner_revision_validation_error'),
            message: _validationMessage!,
            tone: _BannerTone.warning,
          ),
        ],
        if (_offTopicMessage != null) ...[
          const SizedBox(height: 8),
          _FeedbackBanner(
            key: const Key('planner_revision_off_topic_banner'),
            message: _offTopicMessage!,
            tone: _BannerTone.info,
          ),
        ],
        if (_transientErrorMessage != null) ...[
          const SizedBox(height: 8),
          _TransientErrorBox(
            key: const Key('planner_revision_error_banner'),
            message: _transientErrorMessage!,
            onRetry: _isLoading ? null : _submit,
          ),
        ],
        const SizedBox(height: 14),
        FilledButton(
          key: const Key('planner_revision_submit_button'),
          onPressed: _isLoading ? null : _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.deepInk,
            foregroundColor: AppTheme.white,
            disabledBackgroundColor: AppTheme.deepInk.withValues(alpha: 0.6),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
          ),
          child:
              _isLoading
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
        const SizedBox(height: 4),
        TextButton(
          key: const Key('planner_revision_cancel_button'),
          onPressed: _isLoading ? null : _cancel,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.slateText,
            minimumSize: const Size.fromHeight(40),
          ),
          child: const Text(
            'Batalkan Revisi',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _buildResultSection(NumberFormat currency) {
    final result = _result!;
    final revised = _revisedOption!;
    final diff = _diff!;
    final explanation = result.revisionExplanation;
    final framework = revised.framework;
    final hasTarget =
        widget.input.primaryGoal == PrimaryFinancialGoal.specificTarget &&
        widget.input.customGoalAmount > 0;

    return Column(
      key: const Key('planner_revision_result'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Sanggahan Dipahami',
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        _ResultCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Penjelasan AI',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                explanation.acknowledgedFeedback,
                key: const Key('planner_revision_ack'),
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 12.5,
                  height: 18 / 12.5,
                ),
              ),
              if (explanation.changesMade.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Perubahan yang dilakukan',
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                for (var i = 0; i < explanation.changesMade.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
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
              if (explanation.constraintNote != null) ...[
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
            ],
          ),
        ),
        if (framework != null && !framework.isEmpty) ...[
          const SizedBox(height: 10),
          _ResultCard(
            key: const Key('planner_revision_framework_card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Kerangka Rujukan Baru',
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
                  const SizedBox(height: 5),
                  Text(
                    framework.basis,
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
          ),
        ],
        const SizedBox(height: 10),
        _ResultCard(
          key: const Key('planner_revision_comparison'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Sebelum vs Sesudah',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _ComparisonSummary(
                key: const Key('planner_revision_daily_comparison'),
                label: 'Jatah Hari Ini',
                before: '${currency.format(diff.beforeDailyAllowance)}/hari',
                after: '${currency.format(diff.afterDailyAllowance)}/hari',
                delta: diff.deltaDailyAllowance,
                currency: currency,
                deltaSuffix: '/hari',
              ),
              const SizedBox(height: 8),
              _ComparisonSummary(
                key: const Key('planner_revision_saving_comparison'),
                label: 'Tabungan Bulanan',
                before: '${currency.format(diff.beforeSavingAmount)}/bln',
                after: '${currency.format(diff.afterSavingAmount)}/bln',
                delta: diff.deltaSavingAmount,
                currency: currency,
                deltaSuffix: '/bln',
              ),
              if (hasTarget) ...[
                const SizedBox(height: 8),
                _ComparisonSummary(
                  key: const Key('planner_revision_target_comparison'),
                  label: 'Estimasi Target Impian',
                  before: _monthsLabel(diff.beforeTargetMonths),
                  after: _monthsLabel(diff.afterTargetMonths),
                  delta: diff.deltaTargetMonths,
                  currency: currency,
                  isTargetMonths: true,
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Perubahan Kategori',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              for (final category in diff.categories) ...[
                _CategoryDiffRow(
                  key: Key('planner_revision_category_${category.category}'),
                  category: category,
                  currency: currency,
                ),
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          key: const Key('planner_revision_apply_button'),
          onPressed: _isLoading ? null : _applyRevision,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.deepInk,
            foregroundColor: AppTheme.white,
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Pakai Revisi Ini',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('planner_revision_revise_again_button'),
          onPressed: _turn < 3 && !_isLoading ? _reviseAgain : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.deepInk,
            minimumSize: const Size.fromHeight(46),
            side: const BorderSide(color: AppTheme.trackNeutral),
            shape: const StadiumBorder(),
          ),
          child: const Text(
            'Sanggah Lagi',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        if (_turn >= 3) ...[
          const SizedBox(height: 4),
          const Text(
            'Batas 3 putaran sanggahan tercapai.',
            key: Key('planner_revision_turn_limit'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 4),
        TextButton(
          key: const Key('planner_revision_cancel_button'),
          onPressed: _isLoading ? null : _cancel,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.slateText,
            minimumSize: const Size.fromHeight(40),
          ),
          child: const Text(
            'Batalkan Revisi',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  String _monthsLabel(int? months) {
    if (months == null) return 'Belum tercapai';
    if (months <= 0) return 'Tercapai';
    return '$months bulan';
  }
}

class _SelectionChip extends StatelessWidget {
  const _SelectionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color:
                selected
                    ? AppTheme.cobaltTint
                    : AppTheme.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color:
                  selected
                      ? AppTheme.electricCobalt.withValues(alpha: 0.42)
                      : AppTheme.trackNeutral,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 5)],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        selected ? AppTheme.electricCobalt : AppTheme.deepInk,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    height: 15 / 11.5,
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

enum _BannerTone { warning, info }

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    super.key,
    required this.message,
    required this.tone,
  });

  final String message;
  final _BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final isWarning = tone == _BannerTone.warning;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color:
            isWarning
                ? AppTheme.redTint.withValues(alpha: 0.7)
                : AppTheme.amberTint.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              isWarning
                  ? AppTheme.redDanger.withValues(alpha: 0.26)
                  : AppTheme.amberWarning.withValues(alpha: 0.32),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              isWarning ? Icons.error_outline : Icons.info_outline,
              size: 15,
              color: isWarning ? AppTheme.redDanger : AppTheme.amberWarning,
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
    );
  }
}

class _TransientErrorBox extends StatelessWidget {
  const _TransientErrorBox({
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
        color: AppTheme.redTint.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.redDanger.withValues(alpha: 0.24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.wifi_off_outlined,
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
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('planner_revision_retry_button'),
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.deepInk,
              foregroundColor: AppTheme.white,
              minimumSize: const Size.fromHeight(42),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Coba Lagi',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: child,
    );
  }
}

class _ComparisonSummary extends StatelessWidget {
  const _ComparisonSummary({
    super.key,
    required this.label,
    required this.before,
    required this.after,
    required this.delta,
    required this.currency,
    this.deltaSuffix = '',
    this.isTargetMonths = false,
  });

  final String label;
  final String before;
  final String after;
  final int? delta;
  final NumberFormat currency;
  final String deltaSuffix;
  final bool isTargetMonths;

  @override
  Widget build(BuildContext context) {
    final deltaValue = delta;
    final deltaText = _deltaLabel(deltaValue);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.slateText,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '$before → $after',
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            if (deltaValue != null && deltaValue != 0)
              Text(
                deltaText,
                style: TextStyle(
                  color: _deltaColor(deltaValue, isTargetMonths),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              )
            else if (deltaValue == 0)
              const Text(
                'Tetap',
                style: TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ],
    );
  }

  String _deltaLabel(int? value) {
    if (value == null) return '';
    if (isTargetMonths) {
      final sign = value > 0 ? '+' : '-';
      return '$sign${value.abs()} bln';
    }
    final sign = value > 0 ? '+' : '-';
    return '$sign${currency.format(value.abs())}$deltaSuffix';
  }
}

class _CategoryDiffRow extends StatelessWidget {
  const _CategoryDiffRow({
    super.key,
    required this.category,
    required this.currency,
  });

  final PlannerCategoryRevisionDelta category;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final delta = category.deltaAmount;
    final deltaText =
        delta == 0
            ? 'Tetap'
            : '${delta > 0 ? '+' : '-'}${currency.format(delta.abs())}';
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBg.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              category.isLocked
                  ? AppTheme.electricCobalt.withValues(alpha: 0.26)
                  : AppTheme.trackNeutral.withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  category.category,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (category.isLocked) ...[
                const SizedBox(width: 6),
                Container(
                  key: Key('planner_revision_locked_${category.category}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cobaltTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock,
                        size: 11,
                        color: AppTheme.electricCobalt,
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Terjaga',
                        style: TextStyle(
                          color: AppTheme.electricCobalt,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                '${currency.format(category.beforeAmount)} → '
                '${currency.format(category.afterAmount)}',
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              Text(
                deltaText,
                style: TextStyle(
                  color: _deltaColor(delta, false),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Color _deltaColor(int delta, bool isTargetMonths) {
  if (delta == 0) return AppTheme.slateText;
  if (isTargetMonths) {
    return delta < 0 ? AppTheme.emeraldPositive : AppTheme.slateText;
  }
  return delta > 0 ? AppTheme.emeraldPositive : AppTheme.slateText;
}
