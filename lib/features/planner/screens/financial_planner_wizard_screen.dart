import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/settings/widgets/byok_settings_sheet.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/utils/planner_text_sanitizer.dart';
import 'package:provider/provider.dart';

import '../widgets/planner_follow_up_view.dart';
import '../widgets/planner_quota_warning_sheet.dart';
import '../widgets/planner_ui_parts.dart';
import 'financial_plan_result_screen.dart';
import 'planner_onboarding_navigator.dart';

/// Wizard 3 tahap Hybrid Smart Financial Planner dengan UX interaktif.
class FinancialPlannerWizardScreen extends StatefulWidget {
  const FinancialPlannerWizardScreen({
    super.key,
    this.isOnboardingFlow = false,
    this.onboardingHomeBuilder,
  });

  final bool isOnboardingFlow;
  final WidgetBuilder? onboardingHomeBuilder;

  @override
  State<FinancialPlannerWizardScreen> createState() =>
      _FinancialPlannerWizardScreenState();
}

class _FinancialPlannerWizardScreenState
    extends State<FinancialPlannerWizardScreen> {
  int _step = 0; // 0, 1, 2 = Tahap 1; 3 = Tahap 2 (Follow-Up AI)
  int _stepDirection = 1; // 1 = maju (geser ke kiri), -1 = mundur (geser ke kanan)
  FinancialPlanCoreInput _input = const FinancialPlanCoreInput();
  List<PlannerFollowUpQuestion> _questions = const <PlannerFollowUpQuestion>[];
  List<PlannerFollowUpAnswer> _answers = const <PlannerFollowUpAnswer>[];
  bool _showDraftBanner = false;
  String? _stepError;
  bool _didRestoreProviderState = false;

  final _monthlyIncomeCtrl = TextEditingController();
  final _minIncomeCtrl = TextEditingController();
  final _sideIncomeCtrl = TextEditingController();
  final _dependentCountCtrl = TextEditingController();
  final _housingCtrl = TextEditingController();
  final _familySupportCtrl = TextEditingController();
  final _otherFixedCtrl = TextEditingController();
  final _debtPaymentCtrl = TextEditingController();
  final _debtMonthsCtrl = TextEditingController();
  final _emergencyCtrl = TextEditingController();
  final _customGoalNameCtrl = TextEditingController();
  final _customGoalAmountCtrl = TextEditingController();
  final _customGoalMonthsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_restoreProviderState());
  }

  Future<void> _restoreProviderState() async {
    final provider = context.read<FinancialPlanProvider>();
    await provider.ready;
    if (!mounted || _didRestoreProviderState) return;
    _didRestoreProviderState = true;

    final draft = provider.draft;
    if (draft != null) {
      if (widget.isOnboardingFlow) {
        setState(() => _applyDraft(draft));
      } else {
        setState(() => _showDraftBanner = true);
      }
      return;
    }

    final activePlan = provider.activePlan;
    if (activePlan != null) {
      setState(() => _hydrateFromInput(activePlan.input));
    }
  }

  void _applyDraft(FinancialPlanDraft draft) {
    _hydrateFromInput(draft.input);
    _questions = draft.questions;
    _answers = draft.answers;
    final targetStep =
        draft.currentStep == 3 && draft.questions.isEmpty
            ? 2
            : draft.currentStep;
    _stepDirection = targetStep >= _step ? 1 : -1;
    _step = targetStep;
    _showDraftBanner = false;
    _stepError = null;
  }

  void _hydrateFromInput(FinancialPlanCoreInput src) {
    _input = src;
    _monthlyIncomeCtrl.text = RupiahInputFormatter.formatDigits(
      src.monthlyIncome,
    );
    _minIncomeCtrl.text = RupiahInputFormatter.formatDigits(
      src.minimumMonthlyIncome,
    );
    _sideIncomeCtrl.text = RupiahInputFormatter.formatDigits(src.sideIncome);
    _dependentCountCtrl.text =
        src.dependentCount > 0 ? '${src.dependentCount}' : '';
    _housingCtrl.text = RupiahInputFormatter.formatDigits(src.housingCost);
    _familySupportCtrl.text = RupiahInputFormatter.formatDigits(
      src.familySupportCost,
    );
    _otherFixedCtrl.text = RupiahInputFormatter.formatDigits(
      src.otherFixedCost,
    );
    _debtPaymentCtrl.text = RupiahInputFormatter.formatDigits(
      src.monthlyDebtPayment,
    );
    _debtMonthsCtrl.text =
        src.debtRemainingMonths > 0 ? '${src.debtRemainingMonths}' : '';
    _emergencyCtrl.text = RupiahInputFormatter.formatDigits(
      src.currentEmergencyFund,
    );
    _customGoalNameCtrl.text = src.customGoalName;
    _customGoalAmountCtrl.text = RupiahInputFormatter.formatDigits(
      src.customGoalAmount,
    );
    _customGoalMonthsCtrl.text =
        src.customGoalMonths > 0 ? '${src.customGoalMonths}' : '';
    _notesCtrl.text = src.personalNotes;
  }

  @override
  void dispose() {
    _monthlyIncomeCtrl.dispose();
    _minIncomeCtrl.dispose();
    _sideIncomeCtrl.dispose();
    _dependentCountCtrl.dispose();
    _housingCtrl.dispose();
    _familySupportCtrl.dispose();
    _otherFixedCtrl.dispose();
    _debtPaymentCtrl.dispose();
    _debtMonthsCtrl.dispose();
    _emergencyCtrl.dispose();
    _customGoalNameCtrl.dispose();
    _customGoalAmountCtrl.dispose();
    _customGoalMonthsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  int _parseInt(TextEditingController ctrl) {
    final digits = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  FinancialPlanCoreInput _collectInput() {
    return _input.copyWith(
      monthlyIncome: _parseInt(_monthlyIncomeCtrl),
      minimumMonthlyIncome: _parseInt(_minIncomeCtrl),
      sideIncome: _parseInt(_sideIncomeCtrl),
      dependentCount:
          _input.dependentStatus == DependentStatus.single
              ? 0
              : _parseInt(_dependentCountCtrl),
      housingCost: _parseInt(_housingCtrl),
      familySupportCost: _parseInt(_familySupportCtrl),
      otherFixedCost: _parseInt(_otherFixedCtrl),
      monthlyDebtPayment: _parseInt(_debtPaymentCtrl),
      debtRemainingMonths: _parseInt(_debtMonthsCtrl),
      currentEmergencyFund: _parseInt(_emergencyCtrl),
      customGoalName: PlannerTextSanitizer.customGoalName(
        _customGoalNameCtrl.text,
      ),
      customGoalAmount: _parseInt(_customGoalAmountCtrl),
      customGoalMonths: _parseInt(_customGoalMonthsCtrl),
      personalNotes: PlannerTextSanitizer.personalNotes(_notesCtrl.text),
    );
  }

  void _onFieldChanged() {
    setState(() {
      _stepError = null;
      _input = _collectInput();
    });
  }

  Future<void> _saveCurrentDraft(int nextStep) async {
    final collected = _collectInput();
    _input = collected;
    await context.read<FinancialPlanProvider>().saveDraft(
      FinancialPlanDraft(
        currentStep: nextStep,
        input: collected,
        questions: _questions,
        answers: _answers,
        updatedAt: DateTime.now(),
      ),
    );
  }

  String? _validatePlannerAmounts() {
    final controllers = <TextEditingController>[
      _monthlyIncomeCtrl,
      _minIncomeCtrl,
      _sideIncomeCtrl,
      _housingCtrl,
      _familySupportCtrl,
      _otherFixedCtrl,
      _debtPaymentCtrl,
      _emergencyCtrl,
      _customGoalAmountCtrl,
    ];
    for (final controller in controllers) {
      final error = MoneyAmountValidator.validateDigitsText(controller.text);
      if (error != null) return error;
    }
    return null;
  }

  Future<void> _nextFromStep() async {
    final collected = _collectInput();
    _input = collected;

    if (_step == 0 && collected.monthlyIncome <= 0) {
      setState(
        () => _stepError = 'Isi pemasukan utama bulanan terlebih dahulu.',
      );
      return;
    }

    final amountError = _validatePlannerAmounts();
    if (amountError != null) {
      setState(() => _stepError = amountError);
      return;
    }

    if (_step < 2) {
      final next = _step + 1;
      await _saveCurrentDraft(next);
      if (!mounted) return;
      setState(() {
        _stepError = null;
        _stepDirection = 1;
        _step = next;
      });
      return;
    }

    await _saveCurrentDraft(2);
    if (!mounted) return;
    await _proceedToFollowUpOrWarning();
  }

  Future<void> _proceedToFollowUpOrWarning() async {
    if (!mounted) return;
    final settings = context.read<SettingsProvider>();
    final byok = context.read<ByokProvider>();
    final planner = context.read<FinancialPlanProvider>();
    while (mounted) {
      if (!byok.isActive && settings.lastKnownChatQuota == 0) {
        final shouldRetry = await _handleQuotaOrOfflineWarning(
          isQuotaExhausted: true,
        );
        if (!mounted || !shouldRetry) return;
        continue;
      }

      final result = await planner.fetchFollowUp(_input);
      if (!mounted) return;
      switch (result) {
        case PlannerFollowUpSuccess(:final questions):
          setState(() {
            _questions = questions;
            _stepDirection = 1;
            _step = 3;
          });
          await _saveCurrentDraft(3);
          return;
        case PlannerFollowUpFailure(:final isQuotaExhausted, :final message):
          final shouldRetry = await _handleQuotaOrOfflineWarning(
            isQuotaExhausted: isQuotaExhausted,
            detailMessage: message,
          );
          if (!mounted || !shouldRetry) return;
          continue;
        case PlannerFollowUpCancelled():
          return;
      }
    }
  }

  Future<bool> _handleQuotaOrOfflineWarning({
    required bool isQuotaExhausted,
    String? detailMessage,
  }) async {
    final action = await showPlannerQuotaWarningSheet(
      context,
      isQuotaExhausted: isQuotaExhausted,
      detailMessage: detailMessage,
    );
    if (!mounted || action == null) return false;

    switch (action) {
      case PlannerQuotaWarningAction.retry:
        return true;
      case PlannerQuotaWarningAction.saveDraft:
        try {
          await _saveCurrentDraft(_step);
        } catch (error, stackTrace) {
          AppLogger.warn(
            'PLANNER',
            'Gagal menyimpan draf saat keluar dari alur awal',
            error,
          );
          AppLogger.debug('PLANNER', stackTrace.toString());
        }
        if (!mounted) return false;
        if (widget.isOnboardingFlow) {
          await _skipOnboarding();
        } else {
          Navigator.of(context).pop();
        }
        return false;
      case PlannerQuotaWarningAction.openByok:
        final changed = await showByokSettingsSheet(context);
        if (!mounted) return false;
        return changed == true;
      case PlannerQuotaWarningAction.continueStandard:
        final profile = context
            .read<FinancialPlanProvider>()
            .generateStandardProfile(_input, answers: _answers);
        await _openResultScreen(profile);
        return false;
    }
  }

  Future<void> _submitFollowUp(List<PlannerFollowUpAnswer> answers) async {
    _answers = answers;
    await _saveCurrentDraft(3);
    if (!mounted) return;

    final planner = context.read<FinancialPlanProvider>();
    while (mounted) {
      final (profile, failure) = await planner.generateAiProfile(
        input: _input,
        answers: _answers,
      );
      if (!mounted) return;
      if (profile != null) {
        await _openResultScreen(profile);
        return;
      }
      if (failure != null) {
        final shouldRetry = await _handleQuotaOrOfflineWarning(
          isQuotaExhausted: failure.isQuotaExhausted,
          detailMessage: failure.message,
        );
        if (!mounted || !shouldRetry) return;
        continue;
      }
      return;
    }
  }

  Future<void> _openResultScreen(FinancialPlanProfile profile) async {
    final applied = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder:
            (_) => FinancialPlanResultScreen(
              profile: profile,
              isOnboardingFlow: widget.isOnboardingFlow,
              onboardingHomeBuilder: widget.onboardingHomeBuilder,
              onRepersonalize: () {
                Navigator.of(context).pop();
                _proceedToFollowUpOrWarning();
              },
              onRecalculate: () {
                Navigator.of(context).pop();
                setState(() {
                  _stepDirection = -1;
                  _step = 0;
                });
              },
            ),
      ),
    );
    if (applied == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _handleBack() async {
    final planner = context.read<FinancialPlanProvider>();
    if (planner.isLoading) {
      planner.cancelRequest();
      return;
    }
    if (_step > 0 && _step <= 2) {
      setState(() {
        _stepError = null;
        _stepDirection = -1;
        _step--;
      });
      return;
    }
    if (_step == 3) {
      setState(() {
        _stepDirection = -1;
        _step = 2;
      });
      return;
    }
    if (widget.isOnboardingFlow) {
      await _confirmSkipOnboarding();
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _confirmSkipOnboarding() async {
    final leave = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            key: const Key('planner_onboarding_exit_dialog'),
            title: const Text('Lewati penyusunan rencana?'),
            content: const Text(
              'Draf yang sudah kamu isi tetap tersimpan dan bisa dilanjutkan '
              'kapan saja dari menu Statistik atau Pengaturan.',
            ),
            actions: [
              TextButton(
                key: const Key('planner_onboarding_continue'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Lanjut Isi'),
              ),
              FilledButton(
                key: const Key('planner_onboarding_skip_confirm'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.deepInk,
                  foregroundColor: AppTheme.white,
                ),
                child: const Text('Lewati ke Beranda'),
              ),
            ],
          ),
    );
    if (!mounted || leave != true) return;
    await _skipOnboarding();
  }

  Future<void> _skipOnboarding() async {
    await PlannerOnboardingNavigator.completeAndGoHome(
      context,
      homeBuilder: widget.onboardingHomeBuilder,
      message:
          'Kamu bisa menyusun rencana finansial kapan saja di menu Statistik '
          'atau Pengaturan',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<FinancialPlanProvider, bool>(
      (p) => p.isLoading,
    );

    return PopScope(
      canPop: !widget.isOnboardingFlow,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        unawaited(_handleBack());
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: PastelMeshBackground(
          child: SafeArea(
            child: Column(
              children: [
                PlannerTopBar(
                  title: 'Rencana Finansial',
                  subtitle: 'Langkah ${_step + 1} dari 4',
                  onBack: _handleBack,
                  showBackButton: !(widget.isOnboardingFlow && _step == 0),
                  trailing:
                      widget.isOnboardingFlow
                          ? TextButton(
                            key: const Key('planner_skip_button'),
                            onPressed: _skipOnboarding,
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.slateText,
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            child: const Text(
                              'Lewati',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          )
                          : null,
                ),
                PlannerStepBar(currentStep: _step),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    children: [
                      if (_showDraftBanner) ...[
                        _DraftRestoreBanner(
                          onResume: () {
                            final d =
                                context.read<FinancialPlanProvider>().draft;
                            if (d != null) {
                              setState(() => _applyDraft(d));
                            }
                          },
                          onReset: () async {
                            await context
                                .read<FinancialPlanProvider>()
                                .clearDraft();
                            if (!mounted) return;
                            setState(() => _showDraftBanner = false);
                          },
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (isLoading)
                        PlannerAiLoadingCard(
                          title:
                              _step < 3
                                  ? 'Menyiapkan pertanyaan personal...'
                                  : 'Menyusun strategi keuanganmu...',
                          subtitle:
                              _step < 3
                                  ? 'AI sedang membaca profil arus kasmu untuk menyesuaikan pertanyaan.'
                                  : 'Menggabungkan jawabanmu dengan mesin perhitungan Rupiah.',
                          onCancel:
                              () =>
                                  context
                                      .read<FinancialPlanProvider>()
                                      .cancelRequest(),
                        )
                      else
                        _buildStepSwitcher(context, isLoading),
                    ],
                  ),
                ),
                if (_step < 3 && !isLoading)
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                    decoration: BoxDecoration(
                      color: AppTheme.white.withValues(alpha: 0.72),
                      border: Border(
                        top: BorderSide(
                          color: AppTheme.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_stepError != null) ...[
                          Text(
                            _stepError!,
                            key: const Key('planner_step_error'),
                            style: const TextStyle(
                              color: AppTheme.redDanger,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            if (_step > 0) ...[
                              OutlinedButton(
                                key: const Key('planner_prev_button'),
                                onPressed: _handleBack,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.deepInk,
                                  minimumSize: const Size(0, 50),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                child: const Text(
                                  'Kembali',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: FilledButton(
                                key: const Key('planner_next_button'),
                                onPressed: _nextFromStep,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.electricCobalt,
                                  foregroundColor: AppTheme.white,
                                  minimumSize: const Size.fromHeight(50),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  _step < 2
                                      ? 'Lanjut'
                                      : 'Lanjut ke Pendalaman AI',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepSwitcher(BuildContext context, bool isLoading) {
    final stepChild = KeyedSubtree(
      key: ValueKey<int>(_step),
      child: switch (_step) {
        0 => _buildStep1(),
        1 => _buildStep2(),
        2 => _buildStep3(),
        _ => PlannerFollowUpView(
          questions: _questions,
          initialAnswers: _answers,
          isSubmitting: isLoading,
          onSubmit: _submitFollowUp,
        ),
      },
    );

    if (AppMotion.shouldReduceMotion(context)) {
      return stepChild;
    }

    final currentKey = ValueKey<int>(_step);
    final dir = _stepDirection;
    return AnimatedSwitcher(
      key: const Key('planner_step_switcher'),
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 200),
      switchInCurve: AppMotion.emphasizedDecelerate,
      switchOutCurve: AppMotion.emphasizedAccelerate,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final isIncoming = child.key == currentKey;
        final beginOffset =
            isIncoming
                ? Offset(0.08 * dir, 0.0)
                : Offset(-0.08 * dir, 0.0);
        final slide = Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: stepChild,
    );
  }

  Widget _buildStep1() {
    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profil Penghasilan',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih pola pemasukanmu agar basis perhitungan tetap aman.',
            style: TextStyle(color: AppTheme.slateText, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final st in IncomeStability.values)
                PlannerSelectPill(
                  key: Key('planner_income_${st.name}'),
                  label: st.label,
                  selected: _input.incomeStability == st,
                  onTap:
                      () => setState(() {
                        _stepError = null;
                        _input = _input.copyWith(incomeStability: st);
                      }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          PlannerAmountField(
            fieldKey: const Key('planner_monthly_income_field'),
            controller: _monthlyIncomeCtrl,
            label: 'Pemasukan Utama / Bulan',
            hint: '6.000.000',
            presets: const [
              ('3 jt', 3000000),
              ('5 jt', 5000000),
              ('8 jt', 8000000),
              ('10 jt', 10000000),
            ],
            onChanged: _onFieldChanged,
          ),
          _ConditionalExpandSection(
            visible: _input.incomeStability.hasVariableIncome,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                PlannerAmountField(
                  fieldKey: const Key('planner_min_income_field'),
                  controller: _minIncomeCtrl,
                  label: 'Pemasukan Minimum Saat Bulan Sepi',
                  hint: 'Dipakai sebagai basis aman perencanaan',
                  onChanged: _onFieldChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PlannerAmountField(
            controller: _sideIncomeCtrl,
            label: 'Pemasukan Tambahan / Bulan (opsional)',
            onChanged: _onFieldChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    final diag = FinancialPlannerEngine.calculateDiagnosis(_collectInput());
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LiveCashflowPreview(diagnosis: diag, currency: currency),
        const SizedBox(height: 12),
        GlassCard(
          borderRadius: 24,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tanggungan & Kewajiban Tetap',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final dep in DependentStatus.values)
                    PlannerSelectPill(
                      label: dep.label,
                      selected: _input.dependentStatus == dep,
                      onTap:
                          () => setState(
                            () =>
                                _input = _input.copyWith(dependentStatus: dep),
                          ),
                    ),
                ],
              ),
              _ConditionalExpandSection(
                visible: _input.dependentStatus != DependentStatus.single,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    TextField(
                      controller: _dependentCountCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _onFieldChanged(),
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Tanggungan (orang)',
                        hintText: '1',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PlannerAmountField(
                fieldKey: const Key('planner_housing_cost_field'),
                controller: _housingCtrl,
                label: 'Biaya Tempat Tinggal / Kos / KPR',
                onChanged: _onFieldChanged,
              ),
              const SizedBox(height: 12),
              PlannerAmountField(
                controller: _familySupportCtrl,
                label: 'Dukungan Keluarga / Orang Tua',
                onChanged: _onFieldChanged,
              ),
              const SizedBox(height: 12),
              PlannerAmountField(
                controller: _otherFixedCtrl,
                label: 'Kewajiban Tetap Lainnya',
                onChanged: _onFieldChanged,
              ),
              const SizedBox(height: 12),
              Material(
                color: Colors.transparent,
                child: SwitchListTile.adaptive(
                  key: const Key('planner_debt_toggle'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Punya Cicilan Aktif',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  value: _input.hasActiveDebt,
                  onChanged:
                      (val) => setState(
                        () => _input = _input.copyWith(hasActiveDebt: val),
                      ),
                ),
              ),
              _ConditionalExpandSection(
                visible: _input.hasActiveDebt,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    PlannerAmountField(
                      fieldKey: const Key('planner_debt_payment_field'),
                      controller: _debtPaymentCtrl,
                      label: 'Total Cicilan / Bulan',
                      onChanged: _onFieldChanged,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _debtMonthsCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => _onFieldChanged(),
                      decoration: const InputDecoration(
                        labelText: 'Sisa Tenor (bulan)',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dana Darurat & Tujuan Utama',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          PlannerAmountField(
            controller: _emergencyCtrl,
            label: 'Dana Darurat Saat Ini',
            presets: const [
              ('0', 0),
              ('2 jt', 2000000),
              ('5 jt', 5000000),
              ('10 jt', 10000000),
            ],
            onChanged: _onFieldChanged,
          ),
          const SizedBox(height: 16),
          const Text(
            'Fokus Utama',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final goal in PrimaryFinancialGoal.values)
                PlannerSelectPill(
                  key: Key('planner_goal_${goal.name}'),
                  label: goal.label,
                  icon: switch (goal) {
                    PrimaryFinancialGoal.emergencyFund =>
                      HugeIcons.strokeRoundedPiggyBank,
                    PrimaryFinancialGoal.debtFree =>
                      HugeIcons.strokeRoundedInvoice01,
                    PrimaryFinancialGoal.specificTarget =>
                      HugeIcons.strokeRoundedTarget02,
                    PrimaryFinancialGoal.balanced =>
                      HugeIcons.strokeRoundedAnalytics01,
                  },
                  selected: _input.primaryGoal == goal,
                  onTap:
                      () => setState(
                        () => _input = _input.copyWith(primaryGoal: goal),
                      ),
                ),
            ],
          ),
          _ConditionalExpandSection(
            visible: _input.primaryGoal == PrimaryFinancialGoal.specificTarget,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                TextField(
                  key: const Key('planner_custom_goal_name_field'),
                  controller: _customGoalNameCtrl,
                  onChanged: (_) => _onFieldChanged(),
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      PlannerTextSanitizer.customGoalNameMaxLength,
                    ),
                  ],
                  decoration: const InputDecoration(labelText: 'Nama Target'),
                ),
                const SizedBox(height: 10),
                PlannerAmountField(
                  controller: _customGoalAmountCtrl,
                  label: 'Nominal Target',
                  onChanged: _onFieldChanged,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _customGoalMonthsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Target Waktu (bulan)',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            onChanged: (_) => _onFieldChanged(),
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                PlannerTextSanitizer.personalNotesMaxLength,
              ),
            ],
            decoration: const InputDecoration(
              labelText: 'Catatan Pribadi (opsional)',
              hintText: 'Mis. ingin lebih hemat jajan kopi',
            ),
          ),
        ],
      ),
    );
  }
}

class _ConditionalExpandSection extends StatelessWidget {
  const _ConditionalExpandSection({
    required this.visible,
    required this.child,
  });

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);
    return AnimatedSize(
      duration: duration,
      reverseDuration: duration,
      curve: AppMotion.standard,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: duration,
        curve: AppMotion.standard,
        child: visible ? child : const SizedBox.shrink(),
      ),
    );
  }
}

class _LiveCashflowPreview extends StatelessWidget {
  const _LiveCashflowPreview({required this.diagnosis, required this.currency});

  final FinancialDiagnosis diagnosis;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final isDeficit = diagnosis.isDeficit;
    return Container(
      key: const Key('planner_live_cashflow_preview'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.deepInk,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              isDeficit
                  ? AppTheme.redDanger.withValues(alpha: 0.55)
                  : AppTheme.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDeficit ? 'Arus Kas Defisit' : 'Sisa Dana Aman / Bulan',
                  style: TextStyle(
                    color: AppTheme.white.withValues(alpha: 0.72),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  currency.format(diagnosis.disposableIncome),
                  style: TextStyle(
                    color:
                        isDeficit
                            ? AppTheme.redDanger
                            : AppTheme.emeraldPositive,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Basis Aman',
                  style: TextStyle(
                    color: AppTheme.white.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  currency.format(diagnosis.effectiveBaseIncome),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppTheme.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftRestoreBanner extends StatelessWidget {
  const _DraftRestoreBanner({required this.onResume, required this.onReset});

  final VoidCallback onResume;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('planner_draft_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.electricCobalt.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ada draf rencana yang belum selesai',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton(
                onPressed: onResume,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.electricCobalt,
                  foregroundColor: AppTheme.white,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Lanjutkan Draf'),
              ),
              TextButton(onPressed: onReset, child: const Text('Mulai Ulang')),
            ],
          ),
        ],
      ),
    );
  }
}
