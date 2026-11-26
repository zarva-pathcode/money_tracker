import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Latar kanvas Pastel Mesh lembut (#F6F7FA + radial blobs) yang
/// dioptimalkan agar tetap ringan 60fps tanpa overdraw berlebih.
class PastelMeshBackground extends StatelessWidget {
  final Widget child;

  const PastelMeshBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.scaffoldBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const IgnorePointer(
            child: RepaintBoundary(
              child: Stack(
                children: [
                  Positioned(
                    top: -70,
                    left: -90,
                    child: _MeshBlob(size: 320, color: AppTheme.meshSky),
                  ),
                  Positioned(
                    top: -40,
                    right: -80,
                    child: _MeshBlob(size: 310, color: AppTheme.meshLavender),
                  ),
                  Positioned(
                    top: 320,
                    right: -90,
                    child: _MeshBlob(
                      size: 280,
                      color: AppTheme.meshIce,
                      opacity: 0.78,
                    ),
                  ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _MeshBlob extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const _MeshBlob({
    required this.size,
    required this.color,
    this.opacity = 0.9,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: opacity),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}
