import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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

  const NumericKeyboard({
    super.key,
    required this.onKeyPressed,
    required this.onBackspace,
    required this.onSubmit,
    this.onCursorLeft,
    this.onCursorRight,
    this.showToolbar = true,
    this.transparentBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: transparentBackground ? Colors.transparent : AppTheme.scaffoldBg,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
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
                          FontAwesomeIcons.chevronLeft,
                          onCursorLeft!,
                        ),
                      if (onCursorRight != null)
                        _buildControlBtn(
                          FontAwesomeIcons.chevronRight,
                          onCursorRight!,
                        ),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: onSubmit,
                    icon: const FaIcon(
                      FontAwesomeIcons.keyboard,
                      color: AppTheme.electricCobalt,
                      size: 14,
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
      child: Material(
        color: transparentBackground
            ? Colors.transparent
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => onKeyPressed(label),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: transparentBackground
                ? null
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.white),
                  ),
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 22,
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
      child: Material(
        color: transparentBackground ? Colors.transparent : AppTheme.cobaltTint,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => onKeyPressed(value),
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: Text(
              displayLabel,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: transparentBackground
                    ? AppTheme.slateText
                    : AppTheme.electricCobalt,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceBtn() {
    return Expanded(
      child: Material(
        color: transparentBackground
            ? Colors.transparent
            : Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onBackspace,
          onLongPress: onBackspace,
          borderRadius: BorderRadius.circular(14),
          child: const Center(
            child: FaIcon(
              FontAwesomeIcons.deleteLeft,
              color: AppTheme.slateText,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlBtn(FaIconData icon, VoidCallback onTap) {
    return IconButton(
      onPressed: onTap,
      icon: FaIcon(icon, size: 13, color: AppTheme.slateText),
      splashRadius: 18,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    );
  }
}
