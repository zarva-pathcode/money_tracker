import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

/// Pemilih kategori bergaya Glass Squircle monokrom + highlight Electric Cobalt.
class CategoryPicker extends StatelessWidget {
  final String selectedCategory;
  final String transactionType;
  final ValueChanged<String> onCategoryChanged;

  const CategoryPicker({
    super.key,
    required this.selectedCategory,
    required this.transactionType,
    required this.onCategoryChanged,
  });

  @override
  Widget build(BuildContext context) {
    final categories = transactionType == 'expense'
        ? Constants.expenseCategories
        : Constants.incomeCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Kategori',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.slateText,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.start,
          children: categories
              .map((category) => _buildItem(category))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildItem(String category) {
    final isSelected = selectedCategory == category;
    final style = Constants.getCategoryStyle(category);

    return GestureDetector(
      onTap: () => onCategoryChanged(category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.cobaltTint
              : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.electricCobalt : AppTheme.white,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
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
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(
              style.icon,
              color:
                  isSelected ? AppTheme.electricCobalt : AppTheme.slateText,
              size: 18,
            ),
            const SizedBox(height: 6),
            Text(
              category,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? AppTheme.electricCobalt
                    : AppTheme.slateText,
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
