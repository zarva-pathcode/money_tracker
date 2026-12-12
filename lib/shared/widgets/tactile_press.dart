import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_tracker/themes/app_motion.dart';

/// Pembungkus interaksi tekan yang halus dan presisi (berbasis `AnimatedScale`)
/// dengan dukungan drag-cancel aman, haptic opsional, dan `disableAnimations`.
class TactilePress extends StatefulWidget {
  const TactilePress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = cardScale,
    this.pressedOpacity = 1.0,
    this.duration = AppMotion.micro,
    this.enableHaptic = false,
    this.behavior = HitTestBehavior.opaque,
    this.enabled = true,
  });

  /// Skala tekan default untuk kartu kaca / item daftar.
  static const double cardScale = 0.97;

  /// Skala tekan default untuk tombol kompak / pill / numpad.
  static const double buttonScale = 0.96;

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final double pressedOpacity;
  final Duration duration;
  final bool enableHaptic;
  final HitTestBehavior behavior;
  final bool enabled;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _isPressed = false;

  bool get _isInteractive =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  void _setPressed(bool value) {
    if (_isPressed == value || !mounted) return;
    setState(() => _isPressed = value);
  }

  void _handleTap() {
    if (!_isInteractive) return;
    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  void _handleLongPress() {
    if (!_isInteractive || widget.onLongPress == null) return;
    if (widget.enableHaptic) {
      HapticFeedback.mediumImpact();
    }
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final duration = AppMotion.resolveDuration(context, widget.duration);
    final scale =
        (_isPressed && _isInteractive && !reduceMotion)
            ? widget.pressedScale
            : 1.0;
    final curve =
        _isPressed ? AppMotion.tactilePress : AppMotion.tactileRelease;

    Widget content = AnimatedScale(
      scale: scale,
      duration: duration,
      curve: curve,
      child: widget.child,
    );

    if (widget.pressedOpacity < 1.0) {
      final opacity =
          (_isPressed && _isInteractive && !reduceMotion)
              ? widget.pressedOpacity
              : 1.0;
      content = AnimatedOpacity(
        opacity: opacity,
        duration: duration,
        curve: curve,
        child: content,
      );
    }

    return GestureDetector(
      behavior: widget.behavior,
      onTap: _isInteractive && widget.onTap != null ? _handleTap : null,
      onLongPress:
          _isInteractive && widget.onLongPress != null
              ? _handleLongPress
              : null,
      onTapDown: _isInteractive ? (_) => _setPressed(true) : null,
      onTapUp: _isInteractive ? (_) => _setPressed(false) : null,
      onTapCancel: _isInteractive ? () => _setPressed(false) : null,
      child: content,
    );
  }
}
