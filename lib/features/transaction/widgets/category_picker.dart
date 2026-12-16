import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

/// Pemilih kategori bergaya 1-baris horizontal ringkas dengan HugeIcons.
class CategoryPicker extends StatelessWidget {
  final String selectedCategory;
  final String transactionType;
  final ValueChanged<String> onCategoryChanged;
  final double horizontalPadding;

  const CategoryPicker({
    super.key,
    required this.selectedCategory,
    required this.transactionType,
    required this.onCategoryChanged,
    this.horizontalPadding = 0,
  });

  @override
  Widget build(BuildContext context) {
    final categories =
        transactionType == 'expense'
            ? Constants.manualExpenseCategories
            : Constants.manualIncomeCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: const Text(
            'Kategori',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: AppTheme.slateText,
            ),
          ),
        ),
        const SizedBox(height: 9),
        SizedBox(
          height: 62,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 9),
            itemBuilder: (context, index) => _buildItem(categories[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildItem(String category) {
    final isSelected = selectedCategory == category;
    final style = Constants.getCategoryStyle(category);

    return TactilePress(
      pressedScale: TactilePress.buttonScale,
      debounceDuration: Duration.zero,
      enableHaptic: true,
      onTap: () => onCategoryChanged(category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 80,
        height: 62,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color:
              isSelected
                  ? AppTheme.cobaltTint
                  : Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.electricCobalt : AppTheme.white,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: AppTheme.electricCobalt.withValues(alpha: 0.14),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                  : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            HugeIcon(
              icon: style.hugeIcon,
              color: isSelected ? AppTheme.electricCobalt : AppTheme.slateText,
              size: 18,
              strokeWidth: 1.8,
            ),
            const SizedBox(height: 5),
            Text(
              category,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color:
                    isSelected ? AppTheme.electricCobalt : AppTheme.slateText,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
