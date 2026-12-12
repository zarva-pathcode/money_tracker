import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Teks angka finansial dengan interpolasi halus (`TweenAnimationBuilder`),
/// wajib `AppTheme.tabularFigures`, aman di `320px` + `TextScaler.linear(2.0)`
/// via `FittedBox(scaleDown)`, dan mendukung mode privasi (`isMasked`) via
/// `FadeThroughSwitcher` tanpa merender angka acak.
class RollingNumberText extends StatefulWidget {
  const RollingNumberText({
    super.key,
    required this.value,
    required this.formatter,
    this.style,
    this.textAlign = TextAlign.start,
    this.alignment = Alignment.centerLeft,
    this.fitScaleDown = true,
    this.isMasked = false,
    this.maskedText = 'Rp •••••',
    this.duration = AppMotion.normal,
    this.curve = AppMotion.smoothOut,
    this.animateOnMount = false,
  });

  final num value;
  final String Function(num value) formatter;
  final TextStyle? style;
  final TextAlign textAlign;
  final AlignmentGeometry alignment;
  final bool fitScaleDown;
  final bool isMasked;
  final String maskedText;
  final Duration duration;
  final Curve curve;
  final bool animateOnMount;

  @override
  State<RollingNumberText> createState() => _RollingNumberTextState();
}

class _RollingNumberTextState extends State<RollingNumberText> {
  late double _beginValue;

  double _sanitize(num raw) {
    final d = raw.toDouble();
    if (d.isNaN || d.isInfinite) return 0.0;
    return d;
  }

  @override
  void initState() {
    super.initState();
    _beginValue = widget.animateOnMount ? 0.0 : _sanitize(widget.value);
  }

  @override
  void didUpdateWidget(covariant RollingNumberText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isMasked && !widget.isMasked) {
      // Saat unmasking, langsung tampilkan nilai aktual tanpa menggulir dari nilai lama.
      _beginValue = _sanitize(widget.value);
    } else if (oldWidget.value != widget.value) {
      _beginValue = _sanitize(oldWidget.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mergedStyle = (widget.style ?? const TextStyle()).copyWith(
      fontFeatures: AppTheme.tabularFigures,
    );
    final resolvedDuration = AppMotion.resolveDuration(
      context,
      widget.duration,
    );
    final endValue = _sanitize(widget.value);

    Widget buildFittedText(String text) {
      final textWidget = Text(
        text,
        maxLines: 1,
        softWrap: false,
        textAlign: widget.textAlign,
        overflow: widget.fitScaleDown ? TextOverflow.visible : TextOverflow.ellipsis,
        style: mergedStyle,
      );
      if (!widget.fitScaleDown) return textWidget;
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: widget.alignment,
        child: textWidget,
      );
    }

    final Widget content =
        widget.isMasked
            ? KeyedSubtree(
              key: const ValueKey<bool>(true),
              child: buildFittedText(widget.maskedText),
            )
            : KeyedSubtree(
              key: const ValueKey<bool>(false),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: _beginValue, end: endValue),
                duration: resolvedDuration,
                curve: widget.curve,
                builder: (context, animatedValue, _) {
                  return buildFittedText(widget.formatter(animatedValue));
                },
              ),
            );

    return FadeThroughSwitcher(
      duration: AppMotion.fast,
      alignment: widget.alignment,
      child: content,
    );
  }
}
