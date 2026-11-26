import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Segmented pill switcher tipe transaksi bergaya Glass (Tambah & Edit).
class TransactionModeSegment extends StatelessWidget {
  final String currentType;
  final ValueChanged<String> onTypeChanged;

  const TransactionModeSegment({
    super.key,
    required this.currentType,
    required this.onTypeChanged,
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
          _ModeItem(
            selected: currentType == 'expense',
            label: 'Pengeluaran',
            onTap: () => onTypeChanged('expense'),
          ),
          _ModeItem(
            selected: currentType == 'income',
            label: 'Pemasukan',
            onTap: () => onTypeChanged('income'),
          ),
        ],
      ),
    );
  }
}

class _ModeItem extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;

  const _ModeItem({
    required this.selected,
    required this.label,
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
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? AppTheme.deepInk : AppTheme.slateText,
            ),
          ),
        ),
      ),
    );
  }
}
