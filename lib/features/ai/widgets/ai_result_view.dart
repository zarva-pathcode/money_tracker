import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'ai_insight_card.dart';
import 'ai_thread_parts.dart';

/// State hasil: pertanyaan pengguna, jawaban asisten, insight, dan aksi.
class AiResultView extends StatelessWidget {
  final String prompt;
  final AiChatSuccess result;
  final AiChatMode mode;
  final List<AiChatMessage> previousMessages;
  final Future<void> Function(String text) onCopy;
  final VoidCallback onRegenerate;
  final VoidCallback onOpenStatistics;

  const AiResultView({
    super.key,
    required this.prompt,
    required this.result,
    required this.mode,
    this.previousMessages = const <AiChatMessage>[],
    required this.onCopy,
    required this.onRegenerate,
    required this.onOpenStatistics,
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
          for (final message in previousMessages) ...[
            if (message.role == 'user')
              AiUserBubble(text: message.text)
            else
              _PreviousReplyCard(message: message),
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
                const SizedBox(height: 12),
                Text(
                  result.reply,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 14,
                    height: 21 / 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (result.insightCard != null) ...[
                  const SizedBox(height: 14),
                  AiInsightCardView(card: result.insightCard!),
                ],
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final action in actions)
                        if (_pillFor(action) case final pill?) pill,
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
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

class _PreviousReplyCard extends StatelessWidget {
  const _PreviousReplyCard({required this.message});

  final AiChatMessage message;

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
        ],
      ),
    );
  }
}
