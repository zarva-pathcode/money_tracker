import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Segmented pill switcher Pengeluaran / Pemasukan di tab Bulanan.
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
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _ReportModeSegmentItem(
            selected: !isIncome,
            icon: FontAwesomeIcons.arrowUp,
            label: 'Pengeluaran',
            activeColor: Colors.red[700]!,
            onTap: () => onChanged(false),
          ),
          _ReportModeSegmentItem(
            selected: isIncome,
            icon: FontAwesomeIcons.arrowDown,
            label: 'Pemasukan',
            activeColor: Colors.green[700]!,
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
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow:
                selected
                    ? [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.15),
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
                size: 13,
                color: selected ? activeColor : Colors.grey[500],
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.black87 : Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
