import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'ai_insight_card.dart';
import 'ai_thread_parts.dart';

/// Daftar tahap analisis yang ditampilkan sesuai mode AI.
List<String> aiThinkingStepsFor(AiChatMode mode) {
  if (mode == AiChatMode.thinking) {
    return const <String>[
      'Menganalisis transaksi periode ini...',
      'Menghitung pola pengeluaran & kategori utama',
      'Mengevaluasi tren & peluang hemat terbaik',
      'Menyusun rekomendasi mendalam untukmu',
    ];
  }
  return const <String>[
    'Menganalisis transaksi periode ini...',
    'Menghitung pola pengeluaran & kategori utama',
    'Menyusun jawaban yang ringkas untukmu',
  ];
}

/// State loading interaktif: kilau tipis 2px, stopwatch, dan tahap berpikir.
class AiLoadingView extends StatefulWidget {
  final String prompt;
  final AiChatMode mode;
  final List<AiChatMessage> previousMessages;
  final Widget? Function(AiChatMessage message, int index)? actionBuilder;

  const AiLoadingView({
    super.key,
    required this.prompt,
    this.mode = AiChatMode.fast,
    this.previousMessages = const <AiChatMessage>[],
    this.actionBuilder,
  });

  @override
  State<AiLoadingView> createState() => _AiLoadingViewState();
}

class _AiLoadingViewState extends State<AiLoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _expanded = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextReduce = AppMotion.shouldReduceMotion(context);
    _reduceMotion = nextReduce;
    if (_reduceMotion) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      _controller.value = 0.5;
      _timer?.cancel();
      _timer = null;
    } else {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _elapsedSeconds++);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _controller.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final steps = aiThinkingStepsFor(widget.mode);
    final activeStepIndex = (_elapsedSeconds ~/ 2).clamp(0, steps.length - 1);
    final isThinkingMode = widget.mode == AiChatMode.thinking;
    final accentColor =
        isThinkingMode ? AppTheme.electricCobalt : AppTheme.deepInk;
    final headerTitle =
        isThinkingMode
            ? 'Sedang berpikir mendalam'
            : 'Sedang menyiapkan jawaban';

    return ListView(
      key: const ValueKey('ai_loading_view'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        for (var i = 0; i < widget.previousMessages.length; i++) ...[
          if (widget.previousMessages[i].role == 'user')
            AiUserBubble(text: widget.previousMessages[i].text)
          else
            _PreviousLoadingReplyCard(
              message: widget.previousMessages[i],
              actionWidget: widget.actionBuilder?.call(
                widget.previousMessages[i],
                i,
              ),
            ),
          const SizedBox(height: 16),
        ],
        AiUserBubble(text: widget.prompt),
        const SizedBox(height: 16),
        AiCardSurface(
          padding: EdgeInsets.zero,
          fillColor: Colors.white.withValues(alpha: 0.72),
          borderColor: Colors.white.withValues(alpha: 0.88),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  child:
                      _reduceMotion
                          ? SizedBox(
                            height: 2,
                            child: ColoredBox(
                              color: accentColor.withValues(alpha: 0.35),
                            ),
                          )
                          : AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              return _TopSheenBar(
                                progress: _controller.value,
                                accentColor: accentColor,
                              );
                            },
                          ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        key: const Key('ai_thinking_header'),
                        onTap: _toggleExpanded,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              RepaintBoundary(
                                child:
                                    _reduceMotion
                                        ? Container(
                                          width: 9,
                                          height: 9,
                                          decoration: BoxDecoration(
                                            color: accentColor.withValues(
                                              alpha: 0.85,
                                            ),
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
                                                      _controller.value *
                                                          math.pi *
                                                          2,
                                                    );
                                            return Transform.scale(
                                              scale: 0.88 + 0.24 * wave,
                                              child: Container(
                                                width: 9,
                                                height: 9,
                                                decoration: BoxDecoration(
                                                  color: accentColor.withValues(
                                                    alpha: 0.55 + 0.45 * wave,
                                                  ),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  headerTitle,
                                  style: const TextStyle(
                                    color: AppTheme.deepInk,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.deepInk.withValues(
                                    alpha: 0.05,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$_elapsedSeconds dtk',
                                  key: const Key('ai_thinking_timer'),
                                  style: const TextStyle(
                                    color: AppTheme.slateText,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              AnimatedRotation(
                                turns: _expanded ? 0.5 : 0.0,
                                duration: AppMotion.resolveDuration(
                                  context,
                                  AppMotion.fast,
                                ),
                                curve: AppMotion.standard,
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: AppTheme.slateText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedCrossFade(
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          key: const Key('ai_thinking_steps'),
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < steps.length; i++) ...[
                                if (i > 0) const SizedBox(height: 8),
                                _ThinkingStepRow(
                                  label: steps[i],
                                  isDone: i < activeStepIndex,
                                  isActive: i == activeStepIndex,
                                  accentColor: accentColor,
                                ),
                              ],
                            ],
                          ),
                        ),
                        crossFadeState:
                            _expanded
                                ? CrossFadeState.showSecond
                                : CrossFadeState.showFirst,
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.fast,
                        ),
                      ),
                      const SizedBox(height: 14),
                      RepaintBoundary(
                        child:
                            _reduceMotion
                                ? const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _SkeletonLine(
                                      fraction: 1.0,
                                      opacity: 0.065,
                                    ),
                                    SizedBox(height: 8),
                                    _SkeletonLine(
                                      fraction: 0.78,
                                      opacity: 0.055,
                                    ),
                                    SizedBox(height: 8),
                                    _SkeletonLine(
                                      fraction: 0.52,
                                      opacity: 0.045,
                                    ),
                                  ],
                                )
                                : AnimatedBuilder(
                                  animation: _controller,
                                  builder: (context, _) {
                                    final shimmer =
                                        0.04 +
                                        0.045 *
                                            (0.5 +
                                                0.5 *
                                                    math.sin(
                                                      _controller.value *
                                                          math.pi *
                                                          2,
                                                    ));
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _SkeletonLine(
                                          fraction: 1.0,
                                          opacity: shimmer,
                                        ),
                                        const SizedBox(height: 8),
                                        _SkeletonLine(
                                          fraction: 0.78,
                                          opacity: shimmer * 0.85,
                                        ),
                                        const SizedBox(height: 8),
                                        _SkeletonLine(
                                          fraction: 0.52,
                                          opacity: shimmer * 0.7,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopSheenBar extends StatelessWidget {
  const _TopSheenBar({required this.progress, required this.accentColor});

  final double progress;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final beginX = -1.2 + progress * 2.4;
    return SizedBox(
      height: 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(beginX, 0),
            end: Alignment(beginX + 0.8, 0),
            colors: [
              Colors.transparent,
              accentColor.withValues(alpha: 0.65),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

class _ThinkingStepRow extends StatelessWidget {
  const _ThinkingStepRow({
    required this.label,
    required this.isDone,
    required this.isActive,
    required this.accentColor,
  });

  final String label;
  final bool isDone;
  final bool isActive;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child:
              isDone
                  ? const HugeIcon(
                    icon: HugeIcons.strokeRoundedTick02,
                    color: AppTheme.emeraldPositive,
                    size: 14,
                    strokeWidth: 2.0,
                  )
                  : Container(
                    width: 14,
                    height: 14,
                    alignment: Alignment.center,
                    child: Container(
                      width: isActive ? 7 : 5,
                      height: isActive ? 7 : 5,
                      decoration: BoxDecoration(
                        color:
                            isActive
                                ? accentColor
                                : AppTheme.mutedText.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color:
                  isDone
                      ? AppTheme.slateText
                      : isActive
                      ? AppTheme.deepInk
                      : AppTheme.mutedText,
              fontSize: 12.5,
              height: 18 / 12.5,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonLine extends StatelessWidget {
  final double fraction;
  final double opacity;

  const _SkeletonLine({required this.fraction, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: fraction,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: AppTheme.deepInk.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _PreviousLoadingReplyCard extends StatelessWidget {
  const _PreviousLoadingReplyCard({
    required this.message,
    this.actionWidget,
  });

  final AiChatMessage message;
  final Widget? actionWidget;

  @override
  Widget build(BuildContext context) {
    return AiCardSurface(
      fillColor: Colors.white.withValues(alpha: 0.64),
      borderColor: Colors.white.withValues(alpha: 0.85),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Asisten Keuangan',
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message.text,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 14,
              height: 21 / 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          if (message.insightCard != null) ...[
            const SizedBox(height: 14),
            AiInsightCardView(card: message.insightCard!),
          ],
          if (actionWidget != null) actionWidget!,
        ],
      ),
    );
  }
}
