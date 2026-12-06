import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Segmented switch tunggal untuk memilih mode Cepat atau Thinking di composer.
class AiModeSegmentedSwitch extends StatelessWidget {
  final AiChatMode mode;
  final ValueChanged<AiChatMode> onModeChanged;

  const AiModeSegmentedSwitch({
    super.key,
    required this.mode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('ai_mode_bar'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.deepInk.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.deepInk.withValues(alpha: 0.06)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeSegment(
            key: const Key('ai_mode_fast'),
            label: 'Cepat',
            icon: HugeIcons.strokeRoundedFlash,
            selected: mode == AiChatMode.fast,
            onTap: () => onModeChanged(AiChatMode.fast),
          ),
          _ModeSegment(
            key: const Key('ai_mode_thinking'),
            label: 'Thinking',
            icon: HugeIcons.strokeRoundedBrain,
            selected: mode == AiChatMode.thinking,
            onTap: () => onModeChanged(AiChatMode.thinking),
          ),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  final String label;
  final List<List<dynamic>> icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeSegment({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppTheme.white : AppTheme.slateText;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Mode $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppTheme.deepInk : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HugeIcon(
                  icon: icon,
                  color: foreground,
                  size: 12,
                  strokeWidth: 1.9,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 11.5,
                    height: 15 / 11.5,
                    fontWeight: FontWeight.w600,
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
