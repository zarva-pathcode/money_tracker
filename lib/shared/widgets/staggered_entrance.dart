import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_motion.dart';

/// Animasi masuk berurutan (*staggered entrance*) berbasis 1 `AnimationController`
/// + `Interval` tanpa `Timer`/`Future.delayed`, dengan translasi piksel konsisten
/// (`Offset(0, 18)` → `Offset.zero`), batas maksimum indeks (`maxStaggerIndex`),
/// serta parameter [active] agar stagger baru berjalan saat tab/layar tampil.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.stepDelay = AppMotion.staggerStep,
    this.maxStaggerIndex = AppMotion.maxStaggerIndex,
    this.duration = AppMotion.moderate,
    this.beginOffset = const Offset(0, 18),
    this.curve = AppMotion.emphasizedDecelerate,
    this.enabled = true,
    this.active = true,
  });

  final Widget child;
  final int index;
  final Duration stepDelay;
  final int maxStaggerIndex;
  final Duration duration;

  /// Translasi awal dalam piksel logis (default `Offset(0, 18)`).
  final Offset beginOffset;
  final Curve curve;
  final bool enabled;

  /// Menandakan apakah tab/area induk sedang tampil di layar.
  /// Saat berubah dari `false` ke `true`, animasi dipicu dari awal.
  final bool active;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _offset;
  bool _initialized = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _configureAnimations();
  }

  void _configureAnimations() {
    final safeMax = widget.maxStaggerIndex < 0 ? 0 : widget.maxStaggerIndex;
    final clampedIndex = widget.index.clamp(0, safeMax);
    final delayMs = widget.stepDelay.inMilliseconds * clampedIndex;
    final durMs =
        widget.duration.inMilliseconds <= 0 ? 1 : widget.duration.inMilliseconds;
    final totalMs = delayMs + durMs;
    final startRatio = totalMs > 0 ? (delayMs / totalMs).clamp(0.0, 0.95) : 0.0;

    _controller.duration = Duration(milliseconds: totalMs);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(startRatio, 1.0, curve: widget.curve),
    );
    _opacity = curved;
    _offset = Tween<Offset>(
      begin: widget.beginOffset,
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppMotion.shouldReduceMotion(context);
    if (!_initialized) {
      _initialized = true;
      if (!widget.enabled || _reduceMotion) {
        _controller.value = 1.0;
      } else if (widget.active) {
        _controller.forward(from: 0.0);
      } else {
        _controller.value = 0.0;
      }
      return;
    }

    if (!widget.enabled || _reduceMotion) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant StaggeredEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index ||
        oldWidget.stepDelay != widget.stepDelay ||
        oldWidget.maxStaggerIndex != widget.maxStaggerIndex ||
        oldWidget.duration != widget.duration ||
        oldWidget.beginOffset != widget.beginOffset ||
        oldWidget.curve != widget.curve) {
      _configureAnimations();
    }

    if (!widget.enabled || _reduceMotion) {
      _controller.value = 1.0;
      return;
    }

    if (!oldWidget.active && widget.active) {
      _controller.forward(from: 0.0);
    } else if (oldWidget.active && !widget.active) {
      _controller.stop();
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || _reduceMotion) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value.clamp(0.0, 1.0),
          child: Transform.translate(offset: _offset.value, child: child),
        );
      },
    );
  }
}
