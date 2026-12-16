import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_tracker/themes/app_motion.dart';

/// Pembungkus interaksi tekan dengan sensasi klik nyata:
/// - Menyusut cepat saat ditekan (`cardScale = 0.96`, `buttonScale = 0.93`, `90ms`).
/// - Membal mikro saat dilepas (overshoot ~`1.025` lalu diam di `1.0`, `220ms`).
/// - Debounce opsional (default `300ms`) untuk mencegah double-tap tak sengaja.
/// - `delayCallbackForFeel` opsional (`50ms`) agar sensasi tekan terbaca sebelum
///   navigasi/tutup sheet, selalu `0ms` saat `disableAnimations == true` dan
///   dibatalkan aman saat `dispose()`.
class TactilePress extends StatefulWidget {
  const TactilePress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = cardScale,
    this.pressedOpacity = 1.0,
    this.duration = AppMotion.pressDown,
    this.releaseDuration = AppMotion.pressRelease,
    this.debounceDuration = const Duration(milliseconds: 300),
    this.delayCallbackForFeel = false,
    this.enableHaptic = false,
    this.behavior = HitTestBehavior.opaque,
    this.enabled = true,
  });

  /// Skala tekan default untuk kartu kaca / item daftar.
  static const double cardScale = 0.96;

  /// Skala tekan default untuk tombol kompak / pill / numpad.
  static const double buttonScale = 0.93;

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final double pressedOpacity;
  final Duration duration;
  final Duration releaseDuration;
  final Duration debounceDuration;
  final bool delayCallbackForFeel;
  final bool enableHaptic;
  final HitTestBehavior behavior;
  final bool enabled;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;
  bool _isDebouncing = false;
  Timer? _debounceTimer;
  Timer? _callbackTimer;

  bool get _isInteractive =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _scaleAnimation = const AlwaysStoppedAnimation<double>(1.0);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _callbackTimer?.cancel();
    _callbackTimer = null;
    _controller.dispose();
    super.dispose();
  }

  void _animatePressDown() {
    if (!mounted || !_isInteractive) return;
    _isPressed = true;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    if (reduceMotion) {
      _controller.stop();
      _scaleAnimation = const AlwaysStoppedAnimation<double>(1.0);
      setState(() {});
      return;
    }

    final currentScale = _scaleAnimation.value;
    _scaleAnimation = Tween<double>(
      begin: currentScale,
      end: widget.pressedScale,
    ).animate(
      CurvedAnimation(parent: _controller, curve: AppMotion.tactilePress),
    );
    _controller.duration = widget.duration;
    _controller.forward(from: 0.0);
    setState(() {});
  }

  void _animateRelease() {
    if (!mounted || !_isPressed) return;
    _isPressed = false;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    if (reduceMotion) {
      _controller.stop();
      _scaleAnimation = const AlwaysStoppedAnimation<double>(1.0);
      setState(() {});
      return;
    }

    final currentScale = _scaleAnimation.value;
    // Membal mikro ~1.025 lalu settle tenang di 1.0 dalam 220ms.
    _scaleAnimation = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: currentScale,
          end: 1.025,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 55,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1.025,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOutSine)),
        weight: 45,
      ),
    ]).animate(_controller);
    _controller.duration = widget.releaseDuration;
    _controller.forward(from: 0.0);
    setState(() {});
  }

  void _handleTap() {
    if (!_isInteractive || widget.onTap == null) return;

    if (widget.debounceDuration > Duration.zero) {
      if (_isDebouncing) return;
      _isDebouncing = true;
      _debounceTimer?.cancel();
      _debounceTimer = Timer(widget.debounceDuration, () {
        _isDebouncing = false;
      });
    }

    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }

    final reduceMotion = AppMotion.shouldReduceMotion(context);
    if (widget.delayCallbackForFeel && !reduceMotion) {
      _callbackTimer?.cancel();
      _callbackTimer = Timer(const Duration(milliseconds: 50), () {
        if (!mounted) return;
        widget.onTap?.call();
      });
    } else {
      widget.onTap?.call();
    }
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
    Widget content =
        reduceMotion
            ? widget.child
            : AnimatedBuilder(
              animation: _controller,
              child: widget.child,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  alignment: Alignment.center,
                  child: child,
                );
              },
            );

    if (widget.pressedOpacity < 1.0) {
      final opacity =
          (_isPressed && _isInteractive && !reduceMotion)
              ? widget.pressedOpacity
              : 1.0;
      content = AnimatedOpacity(
        opacity: opacity,
        duration: AppMotion.resolveDuration(context, widget.duration),
        curve: AppMotion.tactilePress,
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
      onTapDown: _isInteractive ? (_) => _animatePressDown() : null,
      onTapUp: _isInteractive ? (_) => _animateRelease() : null,
      onTapCancel: _isInteractive ? _animateRelease : null,
      child: content,
    );
  }
}
