import 'package:flutter/material.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_motion.dart';

/// Wrapper kompatibilitas ke [TactilePress] untuk seluruh callsite eksisting.
class AnimatedTap extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scaleDown;
  final Duration duration;
  final bool enableHaptic;

  const AnimatedTap({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleDown = TactilePress.cardScale,
    this.duration = AppMotion.micro,
    this.enableHaptic = false,
  });

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      onTap: onTap,
      pressedScale: scaleDown,
      duration: duration,
      enableHaptic: enableHaptic,
      child: child,
    );
  }
}
