import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'ai_insight_card.dart';

/// Bubble pertanyaan pengguna, rata kanan dengan sudut khas chat.
class AiUserBubble extends StatelessWidget {
  final String text;

  const AiUserBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 278),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppTheme.deepInk,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              text,
              style: const TextStyle(
                color: AppTheme.white,
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu ringkas jawaban asisten sebelumnya di dalam thread percakapan.
class AiPreviousReplyCard extends StatelessWidget {
  const AiPreviousReplyCard({
    super.key,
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

/// Permukaan kaca standar untuk kartu jawaban, loading, dan error.
class AiCardSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? fillColor;
  final Color? borderColor;

  const AiCardSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.fillColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor ?? Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.88),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepInk.withValues(alpha: 0.032),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Pill aksi kecil (Salin, Buat Ulang, Statistik) dan CTA error.
class AiActionPill extends StatelessWidget {
  final List<List<dynamic>>? icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool large;

  const AiActionPill({
    super.key,
    this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final contentColor = primary ? AppTheme.white : AppTheme.deepInk;
    final fillColor =
        primary ? AppTheme.deepInk : Colors.white.withValues(alpha: 0.55);
    final borderColor =
        primary ? Colors.transparent : AppTheme.deepInk.withValues(alpha: 0.12);

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: BoxConstraints(minHeight: large ? 46 : 32),
            padding: EdgeInsets.symmetric(
              horizontal: large ? 18 : 12,
              vertical: large ? 10 : 7,
            ),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  HugeIcon(
                    icon: icon!,
                    color: contentColor,
                    size: large ? 16 : 14,
                    strokeWidth: 1.8,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: contentColor,
                      fontSize: large ? 13.5 : 12,
                      fontWeight: FontWeight.w500,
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
