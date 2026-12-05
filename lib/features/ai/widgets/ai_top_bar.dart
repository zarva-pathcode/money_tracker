import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Header Asisten Keuangan: kembali, judul + rentang periode, percakapan baru.
class AiTopBar extends StatelessWidget {
  final String periodLabel;
  final VoidCallback onBack;
  final VoidCallback onNewChat;

  const AiTopBar({
    super.key,
    required this.periodLabel,
    required this.onBack,
    required this.onNewChat,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          _CircleIconButton(
            icon: HugeIcons.strokeRoundedArrowLeft02,
            label: 'Kembali',
            onPressed: onBack,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Asisten Keuangan',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  periodLabel,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _CircleIconButton(
            icon: HugeIcons.strokeRoundedPlusSign,
            label: 'Percakapan baru',
            onPressed: onNewChat,
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final VoidCallback onPressed;

  const _CircleIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
            ),
            child: IconButton(
              onPressed: onPressed,
              tooltip: label,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 42, height: 42),
              icon: HugeIcon(
                icon: icon,
                color: AppTheme.deepInk,
                size: 18,
                strokeWidth: 1.7,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
