import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Wadah Bottom Sheet Floating Frosted Glass (selaras FigCraft `03 · Key Flows & Sheets`).
///
/// Melayang dengan margin `12px` kiri/kanan/bawah, sudut `32px`, `BackdropFilter`
/// blur `24`, serta gradient kaca translucent di atas latar layar yang tetap tajam.
class AppGlassSheet extends StatelessWidget {
  /// Scrim dingin ringan (14% alpha) agar latar layar asal tetap tajam & terbaca.
  static const Color barrierColor = Color(0x24141824);

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxHeightFraction;
  final bool showHandle;

  const AppGlassSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 20),
    this.maxHeightFraction = 0.86,
    this.showHandle = true,
  });

  /// Garis pemisah tipis untuk open rows langsung di atas kaca.
  static Widget hairlineDivider({double indent = 0}) {
    return Container(
      height: 1,
      margin: EdgeInsets.only(left: indent),
      color: AppTheme.deepInk.withValues(alpha: 0.08),
    );
  }

  /// Baris header konsisten: judul kiri dan aksi ringan (Atur/Reset/Batal/Hapus) kanan.
  static Widget headerRow({
    required Widget title,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: title),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing,
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = math.max(media.padding.bottom, media.viewInsets.bottom);

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset + 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: media.size.height * maxHeightFraction,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: AppTheme.deepInk.withValues(alpha: 0.14),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xBAFFFFFF),
                      Color(0xA8F6F9FF),
                      Color(0x9EEEF4FF),
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.92),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showHandle)
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: const Color(0x8094A3B8),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    Flexible(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
