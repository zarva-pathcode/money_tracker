import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Custom Glass Numpad (3x4 + bar kontrol) bergaya Soft Glassmorphism.
class NumericKeyboard extends StatelessWidget {
  final Function(String) onKeyPressed;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;
  final VoidCallback? onCursorLeft;
  final VoidCallback? onCursorRight;
  final bool showToolbar;
  final bool transparentBackground;
  final bool transparentContainer;
  final EdgeInsetsGeometry? padding;

  const NumericKeyboard({
    super.key,
    required this.onKeyPressed,
    required this.onBackspace,
    required this.onSubmit,
    this.onCursorLeft,
    this.onCursorRight,
    this.showToolbar = true,
    this.transparentBackground = false,
    this.transparentContainer = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color:
          (transparentBackground || transparentContainer)
              ? Colors.transparent
              : AppTheme.scaffoldBg,
      padding: padding ?? const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        children: [
          if (showToolbar) ...[
            // Baris kontrol cursor & selesai
            SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      if (onCursorLeft != null)
                        _buildControlBtn(
                          HugeIcons.strokeRoundedArrowLeft01,
                          onCursorLeft!,
                        ),
                      if (onCursorRight != null)
                        _buildControlBtn(
                          HugeIcons.strokeRoundedArrowRight01,
                          onCursorRight!,
                        ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: onSubmit,
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedKeyboard,
                      color: AppTheme.electricCobalt,
                      size: 15,
                      strokeWidth: 1.8,
                    ),
                    label: const Text(
                      'Selesai',
                      style: TextStyle(
                        color: AppTheme.electricCobalt,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
          ],
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      _buildNumberBtn('1'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('2'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('3'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    children: [
                      _buildNumberBtn('4'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('5'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('6'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    children: [
                      _buildNumberBtn('7'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('8'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('9'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Row(
                    children: [
                      _buildCustomBtn('.000', '000'),
                      const SizedBox(width: 8),
                      _buildNumberBtn('0'),
                      const SizedBox(width: 8),
                      _buildBackspaceBtn(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberBtn(String label) {
    return Expanded(
      child: TactilePress(
        pressedScale: TactilePress.buttonScale,
        debounceDuration: Duration.zero,
        delayCallbackForFeel: false,
        enableHaptic: true,
        onTap: () => onKeyPressed(label),
        child: Material(
          color:
              transparentBackground
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration:
                transparentBackground
                    ? null
                    : BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.white),
                    ),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepInk,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomBtn(String value, String displayLabel) {
    return Expanded(
      child: TactilePress(
        pressedScale: TactilePress.buttonScale,
        debounceDuration: Duration.zero,
        delayCallbackForFeel: false,
        enableHaptic: true,
        onTap: () => onKeyPressed(value),
        child: Material(
          color:
              transparentBackground
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration:
                transparentBackground
                    ? null
                    : BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.white),
                    ),
            child: Center(
              child: Text(
                displayLabel,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.slateText,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceBtn() {
    return Expanded(
      child: TactilePress(
        pressedScale: TactilePress.buttonScale,
        debounceDuration: Duration.zero,
        delayCallbackForFeel: false,
        enableHaptic: true,
        onTap: onBackspace,
        onLongPress: onBackspace,
        child: Material(
          color:
              transparentBackground
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration:
                transparentBackground
                    ? null
                    : BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.white),
                    ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedDeletePutBack,
                color: AppTheme.slateText,
                size: 20,
                strokeWidth: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlBtn(List<List<dynamic>> icon, VoidCallback onTap) {
    return IconButton(
      onPressed: onTap,
      icon: HugeIcon(
        icon: icon,
        size: 16,
        strokeWidth: 1.8,
        color: AppTheme.slateText,
      ),
      splashRadius: 18,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    );
  }
}
