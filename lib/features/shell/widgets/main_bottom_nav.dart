import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Bottom navigation bar MainScreen: Home / Report / Plan / Settings
/// dengan coakan (notch) untuk [VoiceFab] di tengah.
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
    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      color: Colors.white,
      elevation: 20,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _MainNavItem(
              icon: FontAwesomeIcons.house,
              label: 'Home',
              index: 0,
              currentIndex: currentIndex,
              onTap: () => onItemSelected(0),
            ),
            _MainNavItem(
              icon: FontAwesomeIcons.chartPie,
              label: 'Report',
              index: 1,
              currentIndex: currentIndex,
              onTap: () => onItemSelected(1),
            ),
            const SizedBox(width: 48),
            _MainNavItem(
              icon: FontAwesomeIcons.piggyBank,
              label: 'Plan',
              index: 2,
              currentIndex: currentIndex,
              onTap: () => onItemSelected(2),
            ),
            _MainNavItem(
              icon: FontAwesomeIcons.gears,
              label: 'Settings',
              index: 3,
              currentIndex: currentIndex,
              onTap: () => onItemSelected(3),
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu item navigasi bawah (ikon + label kecil).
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
    final color =
        isSelected ? Theme.of(context).primaryColor : Colors.grey[400];

    return Expanded(
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
