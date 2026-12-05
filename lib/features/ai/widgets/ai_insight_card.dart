import 'package:flutter/material.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Mini insight card opsional di bawah jawaban asisten.
class AiInsightCardView extends StatelessWidget {
  final AiInsightCard card;

  const AiInsightCardView({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final stackedHeader = textScale >= 1.4;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.deepInk.withValues(alpha: 0.078)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (stackedHeader)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _title(),
                if (card.deltaLabel != null) ...[
                  const SizedBox(height: 6),
                  _deltaBadge(),
                ],
              ],
            )
          else
            Row(
              children: [
                Expanded(child: _title()),
                if (card.deltaLabel != null) ...[
                  const SizedBox(width: 8),
                  _deltaBadge(),
                ],
              ],
            ),
          const SizedBox(height: 10),
          if (stackedHeader) ...[
            _value(),
            if (card.subvalue != null) ...[
              const SizedBox(height: 2),
              _subvalue(),
            ],
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: _value()),
                if (card.subvalue != null) ...[
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: _subvalue(),
                  ),
                ],
              ],
            ),
          if (card.rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              height: 1,
              color: AppTheme.deepInk.withValues(alpha: 0.07),
            ),
            const SizedBox(height: 10),
            for (var index = 0; index < card.rows.length; index++) ...[
              _row(card.rows[index], stacked: stackedHeader),
              if (index != card.rows.length - 1) const SizedBox(height: 7),
            ],
          ],
        ],
      ),
    );
  }

  Widget _title() {
    return Text(
      card.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: AppTheme.slateText,
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _deltaBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _badgeFill(card.deltaTone),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        card.deltaLabel!,
        style: TextStyle(
          color: _toneColor(card.deltaTone),
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _value() {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        card.value,
        maxLines: 1,
        style: const TextStyle(
          color: AppTheme.deepInk,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
    );
  }

  Widget _subvalue() {
    return Text(
      card.subvalue!,
      style: const TextStyle(
        color: AppTheme.slateText,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _row(AiInsightRow row, {required bool stacked}) {
    final label = Text(
      row.label,
      style: const TextStyle(
        color: AppTheme.slateText,
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
      ),
    );
    final value = Text(
      row.value,
      textAlign: TextAlign.right,
      style: TextStyle(
        color:
            row.tone == AiInsightTone.neutral
                ? AppTheme.deepInk
                : _toneColor(row.tone),
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        fontFeatures: AppTheme.tabularFigures,
      ),
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, const SizedBox(height: 2), value],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Expanded(child: label), const SizedBox(width: 8), value],
    );
  }

  static Color _toneColor(AiInsightTone tone) {
    return switch (tone) {
      AiInsightTone.positive => AppTheme.emeraldPositive,
      AiInsightTone.negative => AppTheme.redDanger,
      AiInsightTone.neutral => AppTheme.deepInk,
    };
  }

  static Color _badgeFill(AiInsightTone tone) {
    return switch (tone) {
      AiInsightTone.positive => AppTheme.emeraldTint,
      AiInsightTone.negative => AppTheme.redTint,
      AiInsightTone.neutral => AppTheme.deepInk.withValues(alpha: 0.06),
    };
  }
}
