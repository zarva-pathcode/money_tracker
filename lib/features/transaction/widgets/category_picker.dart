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
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.05,
          ),
          itemCount: categories.length,
          itemBuilder: (context, index) => _buildItem(categories[index]),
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
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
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
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(
              style.icon,
              color:
                  isSelected ? AppTheme.electricCobalt : AppTheme.slateText,
              size: 16,
            ),
            const SizedBox(height: 5),
            Text(
              category,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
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
