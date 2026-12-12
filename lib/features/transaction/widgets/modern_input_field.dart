import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/themes/app_theme.dart';

class ModernInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData? icon;
  final List<List<dynamic>>? hugeIcon;
  final bool readOnly;
  final bool compact;
  final VoidCallback? onTap;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final String? prefixText;
  final TextStyle? textStyle;
  final TextInputAction? textInputAction;

  const ModernInputField({
    super.key,
    required this.controller,
    required this.hintText,
    this.icon,
    this.hugeIcon,
    this.readOnly = false,
    this.compact = false,
    this.onTap,
    this.onSubmitted,
    this.focusNode,
    this.prefixText,
    this.textStyle,
    this.textInputAction,
  }) : assert(icon != null || hugeIcon != null);

  @override
  Widget build(BuildContext context) {
    final radius = compact ? 16.0 : 18.0;
    final iconColor = compact ? AppTheme.mutedText : AppTheme.electricCobalt;
    final iconSize = compact ? 16.0 : 20.0;

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly,
      onTap: onTap,
      onFieldSubmitted: onSubmitted,
      textInputAction: textInputAction,
      style:
          textStyle ??
          TextStyle(
            fontSize: compact ? 13.5 : 15,
            fontWeight: FontWeight.w600,
            color: AppTheme.deepInk,
            fontFeatures: AppTheme.tabularFigures,
          ),
      decoration: InputDecoration(
        isDense: compact,
        hintText: hintText,
        hintStyle: TextStyle(
          color: AppTheme.mutedText,
          fontWeight: FontWeight.w500,
          fontSize: compact ? 12.5 : 14,
        ),
        prefixIcon: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 12),
          child:
              hugeIcon != null
                  ? HugeIcon(
                    icon: hugeIcon!,
                    color: iconColor,
                    size: iconSize,
                    strokeWidth: 1.8,
                  )
                  : Icon(icon, color: iconColor, size: iconSize),
        ),
        prefixIconConstraints: BoxConstraints(minWidth: compact ? 38 : 40),
        prefixText: prefixText,
        prefixStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppTheme.deepInk,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: compact ? 0.78 : 0.85),
        contentPadding: EdgeInsets.symmetric(
          vertical: compact ? 11 : 16,
          horizontal: compact ? 14 : 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppTheme.white),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppTheme.white),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(
            color: AppTheme.electricCobalt,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppTheme.redDanger, width: 1),
        ),
      ),
    );
  }
}
