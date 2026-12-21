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
import 'package:provider/provider.dart';

import '../widgets/plan_result_detail_card.dart';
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
  late final Map<String, FinancialPlanOption> _aiSuggestions;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    if (_profile.lockedCategories.isNotEmpty) {
      final locks = Set<String>.unmodifiable(_profile.lockedCategories);
      _profile = _profile.copyWith(
        options:
            _profile.options
                .map(
                  (opt) =>
                      opt.lockedCategories.isEmpty
                          ? opt.copyWith(lockedCategories: locks)
                          : opt,
                )
                .toList(growable: false),
      );
    }
    _selectedOptionId =
        _profile.selectedOption?.id ??
        (_profile.options.isNotEmpty ? _profile.options.first.id : '');
    _aiSuggestions = <String, FinancialPlanOption>{
      for (final opt in _profile.options) opt.id: opt,
    };
  }

  FinancialPlanOption? get _selectedOption {
    for (final opt in _profile.options) {
      if (opt.id == _selectedOptionId) return opt;
    }
    return _profile.options.isNotEmpty ? _profile.options.first : null;
  }

  void _handleOptionChanged(
    String previousId,
    FinancialPlanOption option,
    FinancialPlanOption suggested,
  ) {
    if (!mounted) return;
    setState(() {
      final hasMatch = _profile.options.any((item) => item.id == previousId);
      final updatedOptions =
          hasMatch
              ? _profile.options
                  .map((item) => item.id == previousId ? option : item)
                  .toList(growable: false)
              : <FinancialPlanOption>[
                ..._profile.options.where((item) => item.id != option.id),
                option,
              ];
      if (previousId != option.id) {
        _aiSuggestions.remove(previousId);
      }
      _aiSuggestions[option.id] = suggested;
      _profile = _profile.copyWith(
        options: updatedOptions,
        selectedOptionId: option.id,
        lockedCategories: option.lockedCategories,
      );
      _selectedOptionId = option.id;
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
    final effectiveSelected = selectedOpt;
    final suggestedOption =
        effectiveSelected == null
            ? null
            : (_aiSuggestions[effectiveSelected.id] ?? effectiveSelected);
    FinancialPlanProvider? planner;
    try {
      planner = context.read<FinancialPlanProvider>();
    } on ProviderNotFoundException {
      planner = null;
    }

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
                      if (effectiveSelected != null) ...[
                        const SizedBox(height: 16),
                        StaggeredEntrance(
                          index: _profile.options.length + 1,
                          child: PlanResultDetailCard(
                            option: effectiveSelected,
                            suggestedOption: suggestedOption!,
                            input: _profile.input,
                            diagnosis: _profile.diagnosis,
                            planner: planner,
                            onOptionChanged: _handleOptionChanged,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              if (diag.isDeficit || effectiveSelected != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                  decoration: const BoxDecoration(
                    color: AppTheme.white,
                    border: Border(
                      top: BorderSide(color: AppTheme.sheetBorder),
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
                          : FilledButton(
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

