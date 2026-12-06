import 'package:flutter/material.dart';

import '../../../models/ai_chat.dart';
import '../../../themes/app_theme.dart';

/// Pemilih mode Cepat/Thinking plus status kuota atau BYOK.
class AiModeBar extends StatelessWidget {
  const AiModeBar({
    super.key,
    required this.mode,
    required this.onModeChanged,
    required this.isByok,
    this.remainingQuota,
  });

  final AiChatMode mode;
  final ValueChanged<AiChatMode> onModeChanged;
  final bool isByok;
  final int? remainingQuota;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            key: const Key('ai_mode_bar'),
            spacing: 8,
            runSpacing: 6,
            children: [
              _ModePill(
                key: const Key('ai_mode_fast'),
                label: 'Cepat',
                selected: mode == AiChatMode.fast,
                onTap: () => onModeChanged(AiChatMode.fast),
              ),
              _ModePill(
                key: const Key('ai_mode_thinking'),
                label: 'Thinking',
                selected: mode == AiChatMode.thinking,
                onTap: () => onModeChanged(AiChatMode.thinking),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _statusLabel(),
            key: const Key('ai_mode_status'),
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel() {
    if (isByok) return 'API Key Pribadi aktif';
    if (remainingQuota != null) {
      return 'Sisa kuota hari ini: $remainingQuota';
    }
    return 'Kuota AI harian';
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppTheme.white : AppTheme.deepInk;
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
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color:
                  selected
                      ? AppTheme.deepInk
                      : Colors.white.withValues(alpha: 0.46),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color:
                    selected
                        ? AppTheme.deepInk
                        : AppTheme.deepInk.withValues(alpha: 0.12),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 12.5,
                height: 16 / 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
