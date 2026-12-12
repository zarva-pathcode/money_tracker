import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_motion.dart';

/// Animasi masuk berurutan (*staggered entrance*) berbasis 1 `AnimationController`
/// + `Interval` tanpa `Timer`/`Future.delayed`, dengan batas maksimum indeks
/// (`maxStaggerIndex`) sehingga selalu aman terhadap `pumpAndSettle()` dan
/// `dispose()` dini.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.stepDelay = AppMotion.staggerStep,
    this.maxStaggerIndex = AppMotion.maxStaggerIndex,
    this.duration = AppMotion.normal,
    this.beginOffset = const Offset(0, 0.04),
    this.curve = AppMotion.smoothOut,
    this.enabled = true,
  });

  final Widget child;
  final int index;
  final Duration stepDelay;
  final int maxStaggerIndex;
  final Duration duration;
  final Offset beginOffset;
  final Curve curve;
  final bool enabled;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final safeMax = widget.maxStaggerIndex < 0 ? 0 : widget.maxStaggerIndex;
    final clampedIndex = widget.index.clamp(0, safeMax);
    final delayMs = widget.stepDelay.inMilliseconds * clampedIndex;
    final durMs =
        widget.duration.inMilliseconds <= 0 ? 1 : widget.duration.inMilliseconds;
    final totalMs = delayMs + durMs;
    final startRatio = totalMs > 0 ? (delayMs / totalMs).clamp(0.0, 0.95) : 0.0;

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );

    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(startRatio, 1.0, curve: widget.curve),
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: widget.beginOffset,
      end: Offset.zero,
    ).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.enabled || AppMotion.shouldReduceMotion(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.shouldReduceMotion(context)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
