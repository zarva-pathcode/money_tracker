import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/ai/screens/ai_assistant_screen.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:provider/provider.dart';

import '../widgets/plan_allocation_editor_sheet.dart';
import '../widgets/planner_revision_sheet.dart';
import '../widgets/planner_ui_parts.dart';
import 'planner_onboarding_navigator.dart';

/// Tahap 3: Halaman hasil diagnosis & strategi Hybrid Smart Financial Planner.
class FinancialPlanResultScreen extends StatefulWidget {
  const FinancialPlanResultScreen({
    super.key,
    required this.profile,
    this.onRepersonalize,
    this.onRecalculate,
    this.isOnboardingFlow = false,
    this.onboardingHomeBuilder,
    this.aiDeepDiveBuilder,
  });

  final FinancialPlanProfile profile;
  final VoidCallback? onRepersonalize;
  final VoidCallback? onRecalculate;
  final bool isOnboardingFlow;
  final WidgetBuilder? onboardingHomeBuilder;
  final WidgetBuilder? aiDeepDiveBuilder;

  @override
  State<FinancialPlanResultScreen> createState() =>
      _FinancialPlanResultScreenState();
}

class _FinancialPlanResultScreenState extends State<FinancialPlanResultScreen> {
  late String _selectedOptionId;
  late FinancialPlanProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _selectedOptionId =
        _profile.selectedOption?.id ??
        (_profile.options.isNotEmpty ? _profile.options.first.id : '');
  }

  FinancialPlanOption? get _selectedOption {
    for (final opt in _profile.options) {
      if (opt.id == _selectedOptionId) return opt;
    }
    return _profile.options.isNotEmpty ? _profile.options.first : null;
  }

  Future<void> _openManualEditor() async {
    final selected = _selectedOption;
    if (selected == null) return;
    final optionForEdit =
        selected.lockedCategories.isEmpty &&
                _profile.lockedCategories.isNotEmpty
            ? selected.copyWith(lockedCategories: _profile.lockedCategories)
            : selected;
    final edited = await showPlanAllocationEditorSheet(
      context,
      option: optionForEdit,
      input: _profile.input,
      diagnosis: _profile.diagnosis,
    );
    if (!mounted || edited == null) return;
    setState(() {
      final updatedOptions = _profile.options
          .map((opt) => opt.id == edited.option.id ? edited.option : opt)
          .toList(growable: false);
      _profile = _profile.copyWith(
        options: updatedOptions,
        lockedCategories: edited.option.lockedCategories,
      );
    });
  }

  Future<void> _openRevision() async {
    final selected = _selectedOption;
    if (selected == null) return;
    final optionForRevise =
        selected.lockedCategories.isEmpty &&
                _profile.lockedCategories.isNotEmpty
            ? selected.copyWith(lockedCategories: _profile.lockedCategories)
            : selected;
    final planner = context.read<FinancialPlanProvider>();
    final result = await showPlannerRevisionSheet(
      context,
      option: optionForRevise,
      input: _profile.input,
      diagnosis: _profile.diagnosis,
      planner: planner,
    );
    if (!mounted || result == null) return;
    setState(() {
      final updatedOptions = _profile.options
          .map(
            (option) =>
                option.id == result.sourceOptionId
                    ? result.revisedOption
                    : option,
          )
          .toList(growable: false);
      _profile = _profile.copyWith(
        options: updatedOptions,
        selectedOptionId: result.revisedOption.id,
        lockedCategories: result.revisedOption.lockedCategories,
      );
      _selectedOptionId = result.revisedOption.id;
    });
  }

  Future<void> _applyPlan() async {
    final provider = context.read<FinancialPlanProvider>();
    PlanProvider? fallbackPlanProvider;
    if (!provider.handlesSavingsGoalSync) {
      try {
        fallbackPlanProvider = context.read<PlanProvider>();
      } on ProviderNotFoundException {
        fallbackPlanProvider = null;
      }
    }
    await provider.applyPlan(
      _profile,
      selectedOptionId: _selectedOptionId,
    );
    if (!provider.handlesSavingsGoalSync && fallbackPlanProvider != null) {
      await fallbackPlanProvider.syncFinancialPlannerGoal(_profile.input);
    }
    if (!mounted) return;
    if (widget.isOnboardingFlow) {
      await PlannerOnboardingNavigator.completeAndGoHome(
        context,
        homeBuilder: widget.onboardingHomeBuilder,
        message: 'Rencana keuangan diterapkan ke anggaran bulanan.',
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Rencana keuangan diterapkan ke anggaran bulanan.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.deepInk,
        ),
      );
    Navigator.of(context).pop(true);
  }

  Future<void> _openAiDeepDive(NumberFormat currency) async {
    final diag = _profile.diagnosis;
    final opt = _selectedOption;
    final prompt =
        diag.isDeficit
            ? 'Tolong bedah solusi arus kas defisit saya: pemasukan aman '
                '${currency.format(diag.effectiveBaseIncome)}, kewajiban tetap '
                '${currency.format(diag.totalFixedObligations)} per bulan. '
                'Langkah efisiensi apa yang paling realistis?'
            : 'Tolong bedah rencana keuangan saya (${opt?.name ?? 'Rencana'}): '
                'pemasukan aman ${currency.format(diag.effectiveBaseIncome)}, '
                'jatah harian ${currency.format(opt?.dailyAllowance ?? 0)}, '
                'tabungan ${currency.format(opt?.savingAmount ?? 0)}/bulan. '
                'Apa risiko dan cara menjaganya tetap konsisten?';

    final aiBuilder =
        widget.aiDeepDiveBuilder ??
        (_) => AiAssistantScreen(initialPrompt: prompt);
    if (widget.isOnboardingFlow) {
      await PlannerOnboardingNavigator.completeAndOpenAi(
        context,
        aiBuilder: aiBuilder,
        homeBuilder: widget.onboardingHomeBuilder,
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: aiBuilder));
  }

  Future<void> _handleBack() async {
    final navigator = Navigator.of(context);
    if (widget.isOnboardingFlow && !navigator.canPop()) {
      await PlannerOnboardingNavigator.completeAndGoHome(
        context,
        homeBuilder: widget.onboardingHomeBuilder,
      );
      return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final isApplying = context.select<FinancialPlanProvider, bool>(
      (p) => p.isApplying,
    );
    final diag = _profile.diagnosis;
    final selectedOpt = _selectedOption;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PastelMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              PlannerTopBar(
                title: 'Hasil Rencana',
                onBack: _handleBack,
                trailing:
                    widget.onRecalculate != null
                        ? TextButton(
                          onPressed: widget.onRecalculate,
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.electricCobalt,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Hitung Ulang',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        )
                        : null,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    _SourceBadgeBanner(
                      isAiPersonalized: _profile.isAiPersonalized,
                      meta: _profile.meta,
                      onRepersonalize: widget.onRepersonalize,
                    ),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      index: 0,
                      child: _DiagnosisHeroCard(
                        diagnosis: diag,
                        currentEmergencyFund:
                            _profile.input.currentEmergencyFund,
                        currency: currency,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (diag.isDeficit)
                      StaggeredEntrance(
                        index: 1,
                        child: _DeficitSection(
                          diagnosis: diag,
                          currency: currency,
                          onAskAi: () => _openAiDeepDive(currency),
                        ),
                      )
                    else ...[
                      const Text(
                        'Pilih Strategi Alokasi',
                        style: TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (
                        var i = 0;
                        i < _profile.options.length;
                        i++
                      ) ...[
                        if (i > 0) const SizedBox(height: 10),
                        StaggeredEntrance(
                          index: i + 1,
                          child: _OptionCard(
                            option: _profile.options[i],
                            selected:
                                _profile.options[i].id == _selectedOptionId,
                            currency: currency,
                            onTap:
                                () => setState(
                                  () =>
                                      _selectedOptionId =
                                          _profile.options[i].id,
                                ),
                          ),
                        ),
                      ],
                      if (selectedOpt != null) ...[
                        const SizedBox(height: 16),
                        StaggeredEntrance(
                          index: _profile.options.length + 1,
                          child: _SelectedStrategyDetailCard(
                            option: selectedOpt,
                            currency: currency,
                            onEditManual: _openManualEditor,
                            onReviseAi: _openRevision,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              if (diag.isDeficit || selectedOpt != null)
                Builder(
                  builder: (context) {
                    final isCompactText =
                        MediaQuery.textScalerOf(context).scale(14) <= 18;
                    return Container(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                      decoration: BoxDecoration(
                        color: AppTheme.white.withValues(alpha: 0.88),
                        border: Border(
                          top: BorderSide(
                            color: AppTheme.white.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      child:
                          diag.isDeficit
                              ? FilledButton.icon(
                                key: const Key('planner_ask_ai_button'),
                                onPressed: () => _openAiDeepDive(currency),
                                icon: const HugeIcon(
                                  icon: HugeIcons.strokeRoundedBubbleChat,
                                  size: 16,
                                  color: AppTheme.white,
                                ),
                                label: const Text(
                                  'Bedah Solusi dengan AI',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.electricCobalt,
                                  foregroundColor: AppTheme.white,
                                  minimumSize: const Size.fromHeight(48),
                                  shape: const StadiumBorder(),
                                ),
                              )
                              : isCompactText
                              ? Row(
                                children: [
                                  OutlinedButton.icon(
                                    key: const Key('planner_ask_ai_button'),
                                    onPressed: () => _openAiDeepDive(currency),
                                    icon: const HugeIcon(
                                      icon: HugeIcons.strokeRoundedBubbleChat,
                                      size: 16,
                                      color: AppTheme.deepInk,
                                    ),
                                    label: const Text(
                                      'Bedah AI',
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.deepInk,
                                      backgroundColor: AppTheme.white
                                          .withValues(alpha: 0.8),
                                      side: const BorderSide(
                                        color: AppTheme.trackNeutral,
                                      ),
                                      minimumSize: const Size(0, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton(
                                      key: const Key('planner_apply_button'),
                                      onPressed: isApplying ? null : _applyPlan,
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            AppTheme.electricCobalt,
                                        foregroundColor: AppTheme.white,
                                        minimumSize: const Size.fromHeight(48),
                                        shape: const StadiumBorder(),
                                      ),
                                      child:
                                          isApplying
                                              ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: AppTheme.white,
                                                    ),
                                              )
                                              : const Text(
                                                'Terapkan Rencana Ini',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                    ),
                                  ),
                                ],
                              )
                              : Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  FilledButton(
                                    key: const Key('planner_apply_button'),
                                    onPressed: isApplying ? null : _applyPlan,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.electricCobalt,
                                      foregroundColor: AppTheme.white,
                                      minimumSize: const Size.fromHeight(48),
                                      shape: const StadiumBorder(),
                                    ),
                                    child:
                                        isApplying
                                            ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppTheme.white,
                                              ),
                                            )
                                            : const Text(
                                              'Terapkan Rencana Ini',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    key: const Key('planner_ask_ai_button'),
                                    onPressed: () => _openAiDeepDive(currency),
                                    icon: const HugeIcon(
                                      icon: HugeIcons.strokeRoundedBubbleChat,
                                      size: 16,
                                      color: AppTheme.deepInk,
                                    ),
                                    label: const Text(
                                      'Bedah Rencana dengan AI',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppTheme.deepInk,
                                      minimumSize: const Size.fromHeight(46),
                                      shape: const StadiumBorder(),
                                    ),
                                  ),
                                ],
                              ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceBadgeBanner extends StatelessWidget {
  const _SourceBadgeBanner({
    required this.isAiPersonalized,
    this.meta,
    this.onRepersonalize,
  });

  final bool isAiPersonalized;
  final dynamic meta;
  final VoidCallback? onRepersonalize;

  @override
  Widget build(BuildContext context) {
    if (isAiPersonalized) {
      return Container(
        key: const Key('planner_ai_badge'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.white.withValues(alpha: 0.76),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppTheme.emeraldPositive.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: AppTheme.emeraldTint,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedTick02,
                  color: AppTheme.emeraldPositive,
                  size: 14,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                meta?.isByok == true
                    ? 'Dipersonalisasi AI · API Key Pribadi'
                    : 'Dipersonalisasi AI · Dikunci Matematika Aplikasi',
                style: const TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const Key('planner_standard_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.amberWarning.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: AppTheme.amberTint,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedAlert02,
                    color: AppTheme.amberWarning,
                    size: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Mode Standar · Tanpa Personalisasi AI',
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Angka dihitung dari rumus arus kas standar tanpa penyesuaian kebiasaan dari AI.',
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
          if (onRepersonalize != null) ...[
            const SizedBox(height: 8),
            TextButton(
              key: const Key('planner_repersonalize_button'),
              onPressed: onRepersonalize,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.electricCobalt,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Personalisasi Ulang dengan AI',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiagnosisHeroCard extends StatelessWidget {
  const _DiagnosisHeroCard({
    required this.diagnosis,
    required this.currentEmergencyFund,
    required this.currency,
  });

  final FinancialDiagnosis diagnosis;
  final int currentEmergencyFund;
  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final score = diagnosis.healthScore;
    final (scoreColor, scoreTrack, scoreLabel) =
        diagnosis.isDeficit
            ? (AppTheme.redDanger, AppTheme.redTint, 'Defisit')
            : score >= 75
            ? (AppTheme.emeraldPositive, AppTheme.emeraldTint, 'Sangat Sehat')
            : score >= 55
            ? (AppTheme.electricCobalt, AppTheme.cobaltTint, 'Cukup Sehat')
            : (AppTheme.amberWarning, AppTheme.amberTint, 'Perlu Perhatian');

    final dtiPercent = (diagnosis.debtToIncomeRatio * 100).round();
    final fixedPercent = (diagnosis.fixedExpenseRatio * 100).round();
    final efProgress =
        diagnosis.recommendedEmergencyFund > 0
            ? (currentEmergencyFund / diagnosis.recommendedEmergencyFund).clamp(
              0.0,
              1.0,
            )
            : 1.0;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.deepInk,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepInk.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin:
                        AppMotion.shouldReduceMotion(context)
                            ? score / 100
                            : 0.0,
                    end: score / 100,
                  ),
                  duration: AppMotion.resolveDuration(context, AppMotion.slow),
                  curve: AppMotion.smoothOut,
                  builder: (context, value, child) {
                    return SizedBox(
                      width: 68,
                      height: 68,
                      child: CustomPaint(
                        painter: _HealthRingPainter(
                          progress: value,
                          color: scoreColor,
                          trackColor: AppTheme.white.withValues(alpha: 0.14),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: RollingNumberText(
                        value: score,
                        formatter: (v) => '${v.round()}',
                        animateOnMount: true,
                        alignment: Alignment.center,
                        textAlign: TextAlign.center,
                        duration: AppMotion.slow,
                        curve: AppMotion.smoothOut,
                        style: const TextStyle(
                          color: AppTheme.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Diagnosis Finansial',
                      style: TextStyle(
                        color: AppTheme.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scoreTrack,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        scoreLabel,
                        style: TextStyle(
                          color: scoreColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _DiagRow(
            label: 'Basis Pemasukan Aman',
            value: currency.format(diagnosis.effectiveBaseIncome),
            onDark: true,
          ),
          const SizedBox(height: 6),
          _DiagRow(
            label: 'Kewajiban Tetap ($fixedPercent%)',
            value: currency.format(diagnosis.totalFixedObligations),
            onDark: true,
          ),
          const SizedBox(height: 6),
          _DiagRow(
            label: 'Rasio Cicilan (DTI)',
            value: '$dtiPercent%',
            onDark: true,
          ),
          const SizedBox(height: 12),
          _DiagRow(
            label:
                'Dana Darurat (${diagnosis.recommendedEmergencyFundMonths} bln)',
            value: currency.format(diagnosis.recommendedEmergencyFund),
            onDark: true,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 7,
              color: AppTheme.white.withValues(alpha: 0.14),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: efProgress,
                heightFactor: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.emeraldPositive,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kekurangan: ${currency.format(diagnosis.emergencyFundGap)}',
            style: TextStyle(
              color: AppTheme.white.withValues(alpha: 0.72),
              fontSize: 11.5,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          if (diagnosis.warnings.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final warn in diagnosis.warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedAlert02,
                        color: AppTheme.amberWarning,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        warn,
                        style: TextStyle(
                          color: AppTheme.white.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 17 / 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _HealthRingPainter extends CustomPainter {
  const _HealthRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HealthRingPainter old) =>
      old.progress != progress || old.color != color;
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({
    required this.label,
    required this.value,
    this.onDark = false,
  });

  final String label;
  final String value;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color:
                  onDark
                      ? AppTheme.white.withValues(alpha: 0.72)
                      : AppTheme.slateText,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: onDark ? AppTheme.white : AppTheme.deepInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeficitSection extends StatelessWidget {
  const _DeficitSection({
    required this.diagnosis,
    required this.currency,
    required this.onAskAi,
  });

  final FinancialDiagnosis diagnosis;
  final NumberFormat currency;
  final VoidCallback onAskAi;

  @override
  Widget build(BuildContext context) {
    final deficitAmount = diagnosis.disposableIncome.abs();
    return GlassCard(
      key: const Key('planner_deficit_card'),
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Arus Kas Defisit / Impas',
            style: TextStyle(
              color: AppTheme.redDanger,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            diagnosis.disposableIncome < 0
                ? 'Kewajiban tetap melebihi pemasukan aman sebesar ${currency.format(deficitAmount)}/bulan.'
                : 'Seluruh pemasukan aman habis untuk kewajiban tetap sehingga belum ada ruang alokasi harian.',
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13,
              height: 19 / 13,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Langkah Evaluasi:\n'
            '1. Tinjau ulang kewajiban tetap atau biaya langganan yang bisa diturunkan.\n'
            '2. Prioritaskan restrukturisasi cicilan bila DTI melebihi 35%.\n'
            '3. Gunakan Asisten AI untuk menyusun skenario efisiensi yang realistis.',
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 12.5,
              height: 19 / 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.option,
    required this.selected,
    required this.currency,
    required this.onTap,
  });

  final FinancialPlanOption option;
  final bool selected;
  final NumberFormat currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final savePct = (option.savingsRate * 100).round();
    return InkWell(
      key: Key('planner_option_${option.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              selected
                  ? AppTheme.white.withValues(alpha: 0.96)
                  : AppTheme.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color:
                selected
                    ? AppTheme.electricCobalt
                    : AppTheme.white.withValues(alpha: 0.95),
            width: selected ? 1.6 : 1.0,
          ),
          boxShadow:
              selected
                  ? [
                    BoxShadow(
                      color: AppTheme.electricCobalt.withValues(alpha: 0.10),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                  : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color:
                        selected ? AppTheme.electricCobalt : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          selected
                              ? AppTheme.electricCobalt
                              : AppTheme.trackNeutral,
                      width: 1.6,
                    ),
                  ),
                  child:
                      selected
                          ? const Center(
                            child: Icon(
                              Icons.circle,
                              size: 7,
                              color: AppTheme.white,
                            ),
                          )
                          : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    option.name,
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (option.isRecommended) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cobaltTint,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppTheme.electricCobalt.withValues(
                            alpha: 0.22,
                          ),
                        ),
                      ),
                      child: const Text(
                        'Paling Cocok',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.electricCobalt,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (option.tagline.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                option.tagline,
                style: const TextStyle(color: AppTheme.slateText, fontSize: 12),
              ),
            ],
            if (option.framework != null &&
                !option.framework!.isEmpty &&
                option.framework!.name.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                key: Key('planner_option_framework_${option.id}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.emeraldTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Kerangka: ${option.framework!.name}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.emeraldPositive,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            PlannerAllocationBar(
              fixedAmount: option.fixedAmount,
              spendingAmount: option.variableAmount + option.lifestyleAmount,
              savingAmount: option.savingAmount,
              height: 6,
            ),
            const SizedBox(height: 10),
            _DiagRow(
              label: 'Jatah Harian',
              value: '${currency.format(option.dailyAllowance)}/hari',
            ),
            const SizedBox(height: 4),
            _DiagRow(
              label: 'Tabungan ($savePct% pemasukan)',
              value: '${currency.format(option.savingAmount)}/bln',
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedStrategyDetailCard extends StatelessWidget {
  const _SelectedStrategyDetailCard({
    required this.option,
    required this.currency,
    required this.onEditManual,
    required this.onReviseAi,
  });

  final FinancialPlanOption option;
  final NumberFormat currency;
  final VoidCallback onEditManual;
  final VoidCallback onReviseAi;

  @override
  Widget build(BuildContext context) {
    final totalSpending = option.variableAmount + option.lifestyleAmount;
    return GlassCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detail ${option.name}',
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          PlannerAllocationBar(
            fixedAmount: option.fixedAmount,
            spendingAmount: totalSpending,
            savingAmount: option.savingAmount,
            showLegend: true,
          ),
          if (option.rationale.isNotEmpty) ...[
            const SizedBox(height: 12),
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
            Container(
              key: const Key('planner_framework_card'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.white.withValues(alpha: 0.76),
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
                      if (option.framework!.name.trim().isNotEmpty)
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
                            option.framework!.name,
                            style: const TextStyle(
                              color: AppTheme.emeraldPositive,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (option.framework!.basis.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      option.framework!.basis,
                      key: const Key('planner_framework_basis'),
                      style: const TextStyle(
                        color: AppTheme.slateText,
                        fontSize: 12,
                        height: 17 / 12,
                      ),
                    ),
                  ],
                  if (option.framework!.whyItFits.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Cocok untukmu: ${option.framework!.whyItFits}',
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
            ),
          ],
          if (option.tradeOff.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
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
                    'Trade-off',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    option.tradeOff,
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
          if (option.actionSteps.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Langkah 30 Hari Pertama',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            for (final step in option.actionSteps)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedTick02,
                        color: AppTheme.emeraldPositive,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        step,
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
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('planner_manual_edit_button'),
            onPressed: onEditManual,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.deepInk,
              minimumSize: const Size.fromHeight(44),
              side: const BorderSide(color: AppTheme.trackNeutral),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Ubah Porsi Manual',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('planner_ai_revision_button'),
            onPressed: onReviseAi,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.deepInk,
              minimumSize: const Size.fromHeight(44),
              side: const BorderSide(color: AppTheme.trackNeutral),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Diskusi / Sanggah AI',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Divider(
            height: 24,
            color: AppTheme.trackNeutral.withValues(alpha: 0.7),
          ),
          const Text(
            'Rincian Anggaran Kategori',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final entry in option.categoryBudgets.entries) ...[
            _CategoryBudgetRow(
              category: entry.key,
              amount: entry.value,
              totalSpending: totalSpending,
              currency: currency,
              rationale: option.rationaleForCategory(entry.key),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _CategoryBudgetRow extends StatelessWidget {
  const _CategoryBudgetRow({
    required this.category,
    required this.amount,
    required this.totalSpending,
    required this.currency,
    this.rationale,
  });

  final String category;
  final int amount;
  final int totalSpending;
  final NumberFormat currency;
  final String? rationale;

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(category);
    final ratio =
        totalSpending > 0 ? (amount / totalSpending).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: style.color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: HugeIcon(icon: style.hugeIcon, color: style.color, size: 14),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      category,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          currency.format(amount),
                          maxLines: 1,
                          style: const TextStyle(
                            color: AppTheme.deepInk,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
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
              if (rationale != null && rationale!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  rationale!,
                  key: Key('planner_category_rationale_$category'),
                  style: const TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 11.5,
                    height: 16 / 11.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
