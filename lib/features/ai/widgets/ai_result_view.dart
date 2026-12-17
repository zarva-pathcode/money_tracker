import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'ai_insight_card.dart';
import 'ai_loading_view.dart';
import 'ai_thread_parts.dart';

/// State hasil: pertanyaan pengguna, jawaban asisten, insight, dan aksi.
class AiResultView extends StatelessWidget {
  final String prompt;
  final AiChatSuccess result;
  final AiChatMode mode;
  final List<AiChatMessage> previousMessages;
  final Duration? thinkingDuration;
  final bool animateReply;
  final int replySequence;
  final Future<void> Function(String text) onCopy;
  final VoidCallback onRegenerate;
  final VoidCallback onOpenStatistics;
  final AiChatMessage? currentMessage;
  final int currentMessageIndex;
  final Widget? Function(AiChatMessage message, int index)? actionBuilder;

  const AiResultView({
    super.key,
    required this.prompt,
    required this.result,
    required this.mode,
    this.previousMessages = const <AiChatMessage>[],
    this.thinkingDuration,
    this.animateReply = false,
    this.replySequence = 0,
    required this.onCopy,
    required this.onRegenerate,
    required this.onOpenStatistics,
    this.currentMessage,
    this.currentMessageIndex = -1,
    this.actionBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final actions = result.suggestedActions;

    return SingleChildScrollView(
      key: const ValueKey('ai_result_view'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < previousMessages.length; i++) ...[
            if (previousMessages[i].role == 'user')
              AiUserBubble(text: previousMessages[i].text)
            else
              AiPreviousReplyCard(
                message: previousMessages[i],
                actionWidget: actionBuilder?.call(previousMessages[i], i),
              ),
            const SizedBox(height: 16),
          ],
          AiUserBubble(text: prompt),
          const SizedBox(height: 16),
          AiCardSurface(
            fillColor: Colors.white.withValues(alpha: 0.72),
            borderColor: Colors.white.withValues(alpha: 0.88),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Asisten Keuangan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.slateText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Baru saja',
                      style: TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _metaLabel(),
                  key: const Key('ai_meta_caption'),
                  style: const TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (thinkingDuration != null) ...[
                  const SizedBox(height: 10),
                  _ThinkingDurationPill(
                    duration: thinkingDuration!,
                    mode: result.meta?.modeUsed ?? mode,
                  ),
                ],
                const SizedBox(height: 12),
                _AnimatedReplyText(
                  key: ValueKey('reply_${replySequence}_${result.reply.hashCode}'),
                  text: result.reply,
                  animate: animateReply,
                ),
                if (result.insightCard != null) ...[
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    index: 1,
                    child: AiInsightCardView(card: result.insightCard!),
                  ),
                ],
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    index: 2,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final action in actions)
                          if (_pillFor(action) case final pill?) pill,
                      ],
                    ),
                  ),
                ],
                if (_currentActionWidget() case final widget?) ...[
                  const SizedBox(height: 4),
                  widget,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _currentActionWidget() {
    final builder = actionBuilder;
    if (builder == null) return null;
    final message =
        currentMessage ??
        (result.action is ChatAnswerOnlyAction
            ? null
            : AiChatMessage(
              role: 'model',
              text: result.reply,
              action: result.action,
              actionStatus:
                  result.action is ChatProposePlanAction ||
                          result.action is ChatProposeRevisionAction
                      ? ChatActionStatus.pending
                      : null,
            ));
    if (message == null || message.action == null) return null;
    return builder(message, currentMessageIndex >= 0 ? currentMessageIndex : 1);
  }

  String _metaLabel() {
    final meta = result.meta;
    final modeUsed = meta?.modeUsed ?? mode;
    final parts = <String>[
      modeUsed == AiChatMode.thinking ? 'Mode Thinking' : 'Mode Cepat',
    ];
    if (meta?.isFallback == true) parts.add('Server Cadangan');
    if (meta?.isByok == true) parts.add('API Key Pribadi');
    return parts.join(' · ');
  }

  Widget? _pillFor(AiSuggestedAction action) {
    return switch (action.type) {
      AiSuggestedActionType.copy => AiActionPill(
        icon: HugeIcons.strokeRoundedCopy01,
        label: action.label,
        onTap: () => onCopy(result.reply),
      ),
      AiSuggestedActionType.regenerate => AiActionPill(
        icon: HugeIcons.strokeRoundedRefresh01,
        label: action.label,
        onTap: onRegenerate,
      ),
      AiSuggestedActionType.openStatistics => AiActionPill(
        icon: HugeIcons.strokeRoundedAnalytics01,
        label: action.label,
        onTap: onOpenStatistics,
      ),
      AiSuggestedActionType.custom => null,
    };
  }
}


class _ThinkingDurationPill extends StatefulWidget {
  const _ThinkingDurationPill({required this.duration, required this.mode});

  final Duration duration;
  final AiChatMode mode;

  @override
  State<_ThinkingDurationPill> createState() => _ThinkingDurationPillState();
}

class _ThinkingDurationPillState extends State<_ThinkingDurationPill> {
  bool _expanded = false;

  String _durationLabel() {
    final seconds = widget.duration.inSeconds;
    if (seconds < 1) return 'Berpikir selama < 1 dtk';
    return 'Berpikir selama $seconds dtk';
  }

  @override
  Widget build(BuildContext context) {
    final steps = aiThinkingStepsFor(widget.mode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          key: const Key('ai_thinking_summary_pill'),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _expanded = !_expanded);
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.deepInk.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedClock01,
                  color: AppTheme.slateText,
                  size: 13,
                  strokeWidth: 1.8,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _durationLabel(),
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
                  duration: AppMotion.resolveDuration(context, AppMotion.fast),
                  curve: AppMotion.standard,
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: AppTheme.slateText,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.deepInk.withValues(alpha: 0.035),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedTick02,
                          color: AppTheme.emeraldPositive,
                          size: 13,
                          strokeWidth: 2.0,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          steps[i],
                          style: const TextStyle(
                            color: AppTheme.slateText,
                            fontSize: 12,
                            height: 17 / 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          crossFadeState:
              _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: AppMotion.resolveDuration(context, AppMotion.fast),
        ),
      ],
    );
  }
}

class _AnimatedReplyText extends StatefulWidget {
  const _AnimatedReplyText({
    super.key,
    required this.text,
    required this.animate,
  });

  final String text;
  final bool animate;

  @override
  State<_AnimatedReplyText> createState() => _AnimatedReplyTextState();
}

class _AnimatedReplyTextState extends State<_AnimatedReplyText>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  late List<int> _runes;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _runes = widget.text.runes.toList(growable: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextReduce = AppMotion.shouldReduceMotion(context);
    final changed = nextReduce != _reduceMotion;
    _reduceMotion = nextReduce;
    if (changed || (_controller == null && _shouldAnimate)) {
      _syncController(restart: false);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedReplyText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final textChanged = oldWidget.text != widget.text;
    if (textChanged) {
      _runes = widget.text.runes.toList(growable: false);
    }
    if (textChanged || oldWidget.animate != widget.animate) {
      _syncController(restart: textChanged);
    }
  }

  bool get _shouldAnimate =>
      widget.animate && _runes.isNotEmpty && !_reduceMotion;

  void _syncController({required bool restart}) {
    if (!_shouldAnimate) {
      _controller?.dispose();
      _controller = null;
      return;
    }

    if (_controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 450),
      )..forward();
    } else if (restart) {
      _controller!.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_reduceMotion || controller == null) {
      return Text(
        widget.text,
        style: const TextStyle(
          color: AppTheme.deepInk,
          fontSize: 14,
          height: 21 / 14,
          fontWeight: FontWeight.w400,
        ),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = AppMotion.smoothOut.transform(controller.value);
        final visibleCount = (_runes.length * t).ceil().clamp(0, _runes.length);
        final visibleText =
            visibleCount >= _runes.length
                ? widget.text
                : String.fromCharCodes(_runes.take(visibleCount));
        return Text(
          visibleText,
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 14,
            height: 21 / 14,
            fontWeight: FontWeight.w400,
          ),
        );
      },
    );
  }
}
