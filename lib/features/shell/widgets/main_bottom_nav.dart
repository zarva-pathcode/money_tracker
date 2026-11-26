import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 10),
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _MainNavItem(
                  icon: FontAwesomeIcons.house,
                  label: 'Beranda',
                  index: 0,
                  currentIndex: currentIndex,
                  onTap: () => onItemSelected(0),
                ),
                _MainNavItem(
                  icon: FontAwesomeIcons.chartSimple,
                  label: 'Statistik',
                  index: 1,
                  currentIndex: currentIndex,
                  onTap: () => onItemSelected(1),
                ),
                const SizedBox(width: 68),
                _MainNavItem(
                  icon: FontAwesomeIcons.bullseye,
                  label: 'Rencana',
                  index: 2,
                  currentIndex: currentIndex,
                  onTap: () => onItemSelected(2),
                ),
                _MainNavItem(
                  icon: FontAwesomeIcons.gear,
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
    );
  }
}

class _MainNavItem extends StatelessWidget {
  final FaIconData icon;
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
    return Expanded(
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          selected: isSelected,
          label: label,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.white : Colors.transparent,
                  shape: BoxShape.circle,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.deepInk.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: FaIcon(
                    icon,
                    color: isSelected ? AppTheme.deepInk : AppTheme.mutedText,
                    size: 18,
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
