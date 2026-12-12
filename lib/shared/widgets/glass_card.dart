import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Kartu permukaan kaca frosted (60% Main layer).
///
/// Secara default [useBlur] bernilai false agar scroll daftar panjang
/// tetap mulus 60fps; aktifkan [useBlur] selektif pada Floating Dock,
/// Bottom Sheet, atau overlay.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool useBlur;
  final Color? color;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.borderRadius = 24,
    this.useBlur = false,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color ?? AppTheme.glassSurface,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: borderColor ?? AppTheme.glassBorder,
        width: 1.1,
      ),
      boxShadow: [
        BoxShadow(
          color: AppTheme.deepInk.withValues(alpha: 0.045),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );

    final inner = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    final card =
        useBlur
            ? ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: inner,
              ),
            )
            : inner;

    if (margin != null) {
      return Padding(padding: margin!, child: card);
    }
    return card;
  }
}

/// Kartu gelap aksen 30% Secondary (#141824) untuk hero Target Impian,
/// sparkline Tabungan Tahunan, dan identitas Pengaturan.
class DarkInkCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;

  const DarkInkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin,
    this.borderRadius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppTheme.deepInk,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepInk.withValues(alpha: 0.16),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );

    if (margin != null) {
      return Padding(padding: margin!, child: card);
    }
    return card;
  }
}
