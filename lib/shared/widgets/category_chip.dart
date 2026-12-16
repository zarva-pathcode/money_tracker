import 'package:flutter/material.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';

class CategoryChip extends StatelessWidget {
  final String category;
  final Function onTap;

  const CategoryChip({super.key, required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      pressedScale: TactilePress.buttonScale,
      debounceDuration: Duration.zero,
      enableHaptic: true,
      onTap: () => onTap(),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          category,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
