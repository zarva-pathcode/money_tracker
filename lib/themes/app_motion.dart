import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Sistem gerak (motion) terpusat Money Tracker yang selaras dengan `DESIGN.md`:
/// tenang, presisi, tanpa pantulan berlebih (`easeOutBack`), serta selalu
/// menghormati preferensi `MediaQuery.disableAnimationsOf(context)`.
class AppMotion {
  const AppMotion._();

  // --- Token Durasi ---
  static const Duration instant = Duration.zero;
  static const Duration pressDown = Duration(milliseconds: 90);
  static const Duration micro = Duration(milliseconds: 110);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration pressRelease = Duration(milliseconds: 220);
  static const Duration tabFadeThrough = Duration(milliseconds: 240);
  static const Duration sheet = Duration(milliseconds: 260);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration moderate = Duration(milliseconds: 340);
  static const Duration slow = Duration(milliseconds: 420);

  // --- Stagger Capped (Zero-Timer, Total <= 670ms) ---
  static const Duration staggerStep = Duration(milliseconds: 55);
  static const int maxStaggerIndex = 6;

  // --- Token Kurva & Spring ---
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve smoothOut = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve tactilePress = Curves.easeOutCubic;
  static const Curve tactileRelease = Curves.easeOutQuart;

  /// Spring nyaris critically damped (ζ ≈ 0.92): responsif dan cepat settle.
  static const SpringDescription snappySpring = SpringDescription(
    mass: 1.0,
    stiffness: 520.0,
    damping: 42.0,
  );

  // --- Helper Aksesibilitas ---

  /// Mengembalikan true bila pengguna/sistem mengaktifkan reduce motion.
  static bool shouldReduceMotion(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  /// Mengembalikan [Duration.zero] saat reduce motion aktif agar tetap instan
  /// dan aman terhadap `pumpAndSettle()`.
  static Duration resolveDuration(BuildContext context, Duration duration) {
    return shouldReduceMotion(context) ? Duration.zero : duration;
  }

  /// Durasi animasi grafik Syncfusion (ms): 0 saat reduce motion, default 450ms.
  static double resolveChartAnimationMs(
    BuildContext context, [
    double ms = 450,
  ]) {
    return shouldReduceMotion(context) ? 0.0 : ms;
  }

  /// Tema transisi halaman global:
  /// - iOS & macOS tetap memakai `CupertinoPageTransitionsBuilder` agar gestur
  ///   swipe-back native tetap berfungsi utuh.
  /// - Android & platform lain memakai transisi Shared-Axis halus yang patuh
  ///   `shouldReduceMotion`.
  static const PageTransitionsTheme pageTransitionsTheme = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.android: _SharedAxisTransitionsBuilder(),
      TargetPlatform.fuchsia: _SharedAxisTransitionsBuilder(),
      TargetPlatform.linux: _SharedAxisTransitionsBuilder(),
      TargetPlatform.windows: _SharedAxisTransitionsBuilder(),
    },
  );
}

/// Builder transisi Shared-Axis horizontal ringan untuk `PageTransitionsTheme`.
class _SharedAxisTransitionsBuilder extends PageTransitionsBuilder {
  const _SharedAxisTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.shouldReduceMotion(context)) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.emphasizedDecelerate,
      reverseCurve: AppMotion.emphasizedAccelerate,
    );
    final slide = Tween<Offset>(
      begin: const Offset(0.06, 0.0),
      end: Offset.zero,
    ).animate(curved);

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(position: slide, child: child),
    );
  }
}

/// Route transisi Shared-Axis (horizontal untuk drill-down, vertical untuk
/// form input / asisten AI) dengan fallback instan saat reduce motion aktif.
class SharedAxisPageRoute<T> extends PageRouteBuilder<T> {
  SharedAxisPageRoute({
    required WidgetBuilder builder,
    Axis axis = Axis.horizontal,
    double slideFraction = 0.06,
    super.transitionDuration = AppMotion.moderate,
    super.reverseTransitionDuration = AppMotion.normal,
    super.settings,
  }) : super(
         pageBuilder: (context, animation, secondaryAnimation) {
           return builder(context);
         },
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           if (AppMotion.shouldReduceMotion(context)) {
             return child;
           }
           final curved = CurvedAnimation(
             parent: animation,
             curve: AppMotion.emphasizedDecelerate,
             reverseCurve: AppMotion.emphasizedAccelerate,
           );
           final begin =
               axis == Axis.horizontal
                   ? Offset(slideFraction, 0.0)
                   : Offset(0.0, slideFraction);
           return FadeTransition(
             opacity: curved,
             child: SlideTransition(
               position: Tween<Offset>(
                 begin: begin,
                 end: Offset.zero,
               ).animate(curved),
               child: child,
             ),
           );
         },
       );
}

/// Route transisi Fade-Through (fade + subtle scale 0.985 → 1.0) untuk
/// perpindahan konteks sejajar tanpa arah navigasi spasial.
class FadeThroughPageRoute<T> extends PageRouteBuilder<T> {
  FadeThroughPageRoute({
    required WidgetBuilder builder,
    super.transitionDuration = AppMotion.normal,
    super.reverseTransitionDuration = AppMotion.fast,
    super.settings,
  }) : super(
         pageBuilder: (context, animation, secondaryAnimation) {
           return builder(context);
         },
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           if (AppMotion.shouldReduceMotion(context)) {
             return child;
           }
           final curved = CurvedAnimation(
             parent: animation,
             curve: AppMotion.standard,
             reverseCurve: AppMotion.emphasizedAccelerate,
           );
           final scale = Tween<double>(begin: 0.985, end: 1.0).animate(curved);
           return FadeTransition(
             opacity: curved,
             child: ScaleTransition(scale: scale, child: child),
           );
         },
       );
}

/// Pembungkus `AnimatedSwitcher` bergaya Fade-Through (fade + subtle scale)
/// yang otomatis patuh pada `AppMotion.resolveDuration`.
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({
    super.key,
    required this.child,
    this.duration = AppMotion.fast,
    this.alignment = Alignment.center,
    this.scaleBegin = 0.985,
  });

  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;
  final double scaleBegin;

  @override
  Widget build(BuildContext context) {
    final resolved = AppMotion.resolveDuration(context, duration);
    if (resolved == Duration.zero) {
      return child;
    }

    return AnimatedSwitcher(
      duration: resolved,
      reverseDuration: resolved,
      switchInCurve: AppMotion.standard,
      switchOutCurve: AppMotion.emphasizedAccelerate,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: alignment,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(
          begin: scaleBegin,
          end: 1.0,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      child: child,
    );
  }
}
