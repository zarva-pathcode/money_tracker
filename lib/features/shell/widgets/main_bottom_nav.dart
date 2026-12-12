import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Floating Frosted Glass Dock MainScreen: Beranda / Statistik / [FAB] / Rencana / Pengaturan.
class MainBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onItemSelected;

  const MainBottomNav({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.94),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepInk.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: RepaintBoundary(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MainNavItem(
                    icon: HugeIcons.strokeRoundedHome01,
                    label: 'Beranda',
                    index: 0,
                    currentIndex: currentIndex,
                    onTap: () => onItemSelected(0),
                  ),
                  _MainNavItem(
                    icon: HugeIcons.strokeRoundedChartColumn,
                    label: 'Statistik',
                    index: 1,
                    currentIndex: currentIndex,
                    onTap: () => onItemSelected(1),
                  ),
                  const SizedBox(width: 64),
                  _MainNavItem(
                    icon: HugeIcons.strokeRoundedTarget02,
                    label: 'Rencana',
                    index: 2,
                    currentIndex: currentIndex,
                    onTap: () => onItemSelected(2),
                  ),
                  _MainNavItem(
                    icon: HugeIcons.strokeRoundedSettings01,
                    label: 'Pengaturan',
                    index: 3,
                    currentIndex: currentIndex,
                    onTap: () => onItemSelected(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MainNavItem extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final int index;
  final int currentIndex;
  final VoidCallback onTap;

  const _MainNavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = currentIndex == index;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);
    return Expanded(
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          selected: isSelected,
          label: label,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            customBorder: const CircleBorder(),
            child: Center(
              child: AnimatedContainer(
                duration: duration,
                curve: AppMotion.smoothOut,
                width: isSelected ? 50 : 40,
                height: isSelected ? 50 : 40,
                decoration: BoxDecoration(
                  color:
                      isSelected
                          ? AppTheme.electricCobalt.withValues(alpha: 0.14)
                          : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AnimatedScale(
                    scale: (isSelected && !reduceMotion) ? 1.06 : 1.0,
                    duration: duration,
                    curve: AppMotion.smoothOut,
                    child: HugeIcon(
                      icon: icon,
                      color:
                          isSelected
                              ? AppTheme.electricCobalt
                              : AppTheme.mutedText,
                      size: 21,
                      strokeWidth: isSelected ? 2.0 : 1.6,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
