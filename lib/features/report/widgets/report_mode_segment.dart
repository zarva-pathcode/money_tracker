import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Segmented pill switcher Pengeluaran / Pemasukan bergaya Glass di tab Bulanan.
class ReportModeSegment extends StatelessWidget {
  final bool isIncome;
  final ValueChanged<bool> onChanged;

  const ReportModeSegment({
    super.key,
    required this.isIncome,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      ),
      child: Row(
        children: [
          _ReportModeSegmentItem(
            selected: !isIncome,
            icon: FontAwesomeIcons.arrowUp,
            label: 'Pengeluaran',
            activeColor: AppTheme.deepInk,
            onTap: () => onChanged(false),
          ),
          _ReportModeSegmentItem(
            selected: isIncome,
            icon: FontAwesomeIcons.arrowDown,
            label: 'Pemasukan',
            activeColor: AppTheme.emeraldPositive,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ReportModeSegmentItem extends StatelessWidget {
  final bool selected;
  final FaIconData icon;
  final String label;
  final Color activeColor;
  final VoidCallback onTap;

  const _ReportModeSegmentItem({
    required this.selected,
    required this.icon,
    required this.label,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.deepInk.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(
                icon,
                size: 12,
                color: selected ? activeColor : AppTheme.mutedText,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppTheme.deepInk : AppTheme.slateText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
