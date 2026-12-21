import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Wadah Bottom Sheet solid Monera (selaras `DESIGN.md`).
///
/// Permukaan `#F6F7FA` opaque dengan sudut atas `24px`, border atas `#E2E8F0`,
/// drag handle, barrier gelap, serta padding bawah aman terhadap keyboard dan
/// navigation bar agar konten di belakang tidak pernah tembus.
class AppGlassSheet extends StatelessWidget {
  /// Scrim gelap lembut agar sheet jelas terpisah dari layar belakang.
  static const Color barrierColor = AppTheme.sheetBarrier;

  /// Gaya animasi modal bottom sheet yang ringkas (~260ms masuk, 180ms keluar)
  /// dan otomatis instan saat `MediaQuery.disableAnimationsOf` aktif.
  static AnimationStyle animationStyle(BuildContext context) {
    return AnimationStyle(
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      reverseDuration: AppMotion.resolveDuration(context, AppMotion.fast),
    );
  }

  /// Helper pembuka modal bottom sheet kaca dengan durasi ringkas yang konsisten.
  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool isScrollControlled = true,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: barrierColor,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      sheetAnimationStyle: animationStyle(context),
      builder: builder,
    );
  }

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
  static Widget headerRow({required Widget title, Widget? trailing}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: title),
        if (trailing != null) ...[const SizedBox(width: 12), trailing],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final resolvedPadding = padding.resolve(Directionality.of(context));
    final bottomSafe =
        resolvedPadding.bottom +
        media.viewInsets.bottom +
        media.padding.bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: media.size.height * maxHeightFraction,
      ),
      child: Material(
        key: const Key('app_glass_sheet_surface'),
        color: AppTheme.sheetSurface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppTheme.sheetBorder)),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              resolvedPadding.left,
              resolvedPadding.top,
              resolvedPadding.right,
              bottomSafe,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHandle)
                  Center(
                    child: Container(
                      key: const Key('app_glass_sheet_handle'),
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.slateText.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                Flexible(child: RepaintBoundary(child: child)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
