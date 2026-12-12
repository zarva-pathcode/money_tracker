import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Header kaca frosted untuk layar Smart Financial Planner.
class PlannerTopBar extends StatelessWidget {
  const PlannerTopBar({
    super.key,
    required this.title,
    this.subtitle,
    required this.onBack,
    this.trailing,
    this.showBackButton = true,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;
  final Widget? trailing;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          if (showBackButton) ...[
            Semantics(
              button: true,
              label: 'Kembali',
              child: ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    child: IconButton(
                      onPressed: onBack,
                      tooltip: 'Kembali',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 40,
                        height: 40,
                      ),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowLeft02,
                        color: AppTheme.deepInk,
                        size: 18,
                        strokeWidth: 1.8,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.slateText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Memformat angka Rupiah otomatis dengan pemisah titik (`6.000.000`).
class RupiahInputFormatter extends TextInputFormatter {
  static String formatDigits(int amount) {
    if (amount <= 0) return '';
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final parsed = int.tryParse(digits);
    if (parsed == null) return oldValue;
    final formatted = formatDigits(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Indikator progres 4 segmen kaca untuk wizard planner.
class PlannerStepBar extends StatelessWidget {
  const PlannerStepBar({super.key, required this.currentStep});

  final int currentStep; // 0..3

  static const List<String> _labels = <String>[
    'Penghasilan',
    'Kewajiban',
    'Tujuan',
    'AI Personal',
  ];

  @override
  Widget build(BuildContext context) {
    final safeStep = currentStep.clamp(0, _labels.length - 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < _labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.fast,
                    ),
                    curve: AppMotion.smoothOut,
                    height: 5,
                    decoration: BoxDecoration(
                      color:
                          i <= safeStep
                              ? AppTheme.electricCobalt
                              : AppTheme.trackNeutral,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${safeStep + 1}. ${_labels[safeStep]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
              Text(
                'Langkah ${safeStep + 1}/${_labels.length}',
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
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

/// Pill pilihan kaca selaras DESIGN.md (menggantikan ChoiceChip bawaan).
class PlannerSelectPill extends StatelessWidget {
  const PlannerSelectPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final List<List<dynamic>>? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          customBorder: const StadiumBorder(),
          child: AnimatedContainer(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.smoothOut,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color:
                  selected
                      ? AppTheme.electricCobalt
                      : AppTheme.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color:
                    selected
                        ? AppTheme.electricCobalt
                        : AppTheme.deepInk.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  HugeIcon(
                    icon: icon!,
                    size: 14,
                    color: selected ? AppTheme.white : AppTheme.deepInk,
                    strokeWidth: 1.8,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected ? AppTheme.white : AppTheme.deepInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Input nominal Rupiah dengan formatter ribuan otomatis & preset cepat.
class PlannerAmountField extends StatelessWidget {
  const PlannerAmountField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.label,
    this.hint,
    this.presets = const <(String, int)>[],
    this.onChanged,
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final String label;
  final String? hint;
  final List<(String, int)> presets;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.slateText,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            RupiahInputFormatter(),
          ],
          onChanged: (_) => onChanged?.call(),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.deepInk,
            fontFeatures: AppTheme.tabularFigures,
          ),
          decoration: InputDecoration(
            hintText: hint ?? '0',
            prefixText: 'Rp ',
            prefixStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.slateText,
            ),
            filled: true,
            fillColor: AppTheme.white.withValues(alpha: 0.85),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppTheme.trackNeutral),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppTheme.electricCobalt,
                width: 1.6,
              ),
            ),
          ),
        ),
        if (presets.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in presets)
                InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    final formatted = RupiahInputFormatter.formatDigits(
                      preset.$2,
                    );
                    controller.value = TextEditingValue(
                      text: formatted,
                      selection: TextSelection.collapsed(
                        offset: formatted.length,
                      ),
                    );
                    onChanged?.call();
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.cobaltTint.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppTheme.electricCobalt.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      preset.$1,
                      style: const TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Kartu loading ringan saat AI menyusun pertanyaan atau strategi.
class PlannerAiLoadingCard extends StatefulWidget {
  const PlannerAiLoadingCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onCancel,
  });

  final String title;
  final String subtitle;
  final VoidCallback onCancel;

  @override
  State<PlannerAiLoadingCard> createState() => _PlannerAiLoadingCardState();
}

class _PlannerAiLoadingCardState extends State<PlannerAiLoadingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.shouldReduceMotion(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    return GlassCard(
      borderRadius: 24,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RepaintBoundary(
              child:
                  reduceMotion
                      ? SizedBox(
                        height: 2,
                        child: ColoredBox(
                          color: AppTheme.electricCobalt.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      )
                      : AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final beginX = -1.2 + _controller.value * 2.4;
                          return SizedBox(
                            height: 2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment(beginX, 0),
                                  end: Alignment(beginX + 0.8, 0),
                                  colors: [
                                    Colors.transparent,
                                    AppTheme.electricCobalt.withValues(
                                      alpha: 0.7,
                                    ),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RepaintBoundary(
                        child:
                            reduceMotion
                                ? Container(
                                  width: 9,
                                  height: 9,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.electricCobalt,
                                    shape: BoxShape.circle,
                                  ),
                                )
                                : AnimatedBuilder(
                                  animation: _controller,
                                  builder: (context, _) {
                                    final wave =
                                        0.5 +
                                        0.5 *
                                            math.sin(
                                              _controller.value * math.pi * 2,
                                            );
                                    return Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: AppTheme.electricCobalt
                                            .withValues(
                                              alpha: 0.5 + 0.5 * wave,
                                            ),
                                        shape: BoxShape.circle,
                                      ),
                                    );
                                  },
                                ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: const TextStyle(
                            color: AppTheme.deepInk,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      color: AppTheme.slateText,
                      fontSize: 12.5,
                      height: 18 / 12.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: widget.onCancel,
                      child: const Text(
                        'Batalkan',
                        style: TextStyle(
                          color: AppTheme.slateText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Batang alokasi proporsional 3 segmen (Kewajiban, Harian, Tabungan).
class PlannerAllocationBar extends StatelessWidget {
  const PlannerAllocationBar({
    super.key,
    required this.fixedAmount,
    required this.spendingAmount,
    required this.savingAmount,
    this.height = 8,
    this.showLegend = false,
  });

  final int fixedAmount;
  final int spendingAmount;
  final int savingAmount;
  final double height;
  final bool showLegend;

  @override
  Widget build(BuildContext context) {
    final total = fixedAmount + spendingAmount + savingAmount;
    final fixedFlex = total > 0 ? math.max(0, fixedAmount) : 1;
    final spendFlex = total > 0 ? math.max(0, spendingAmount) : 1;
    final saveFlex = total > 0 ? math.max(0, savingAmount) : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                if (fixedFlex > 0)
                  Expanded(
                    flex: fixedFlex,
                    child: Container(color: AppTheme.deepInk),
                  ),
                if (spendFlex > 0)
                  Expanded(
                    flex: spendFlex,
                    child: Container(color: AppTheme.electricCobalt),
                  ),
                if (saveFlex > 0)
                  Expanded(
                    flex: saveFlex,
                    child: Container(color: AppTheme.emeraldPositive),
                  ),
              ],
            ),
          ),
        ),
        if (showLegend) ...[
          const SizedBox(height: 8),
          const Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendDot(color: AppTheme.deepInk, label: 'Kewajiban'),
              _LegendDot(color: AppTheme.electricCobalt, label: 'Harian'),
              _LegendDot(color: AppTheme.emeraldPositive, label: 'Tabungan'),
            ],
          ),
        ],
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.slateText,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
