import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/widget_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

/// Bottom sheet kustomisasi widget bergaya Floating Frosted Glass.
Future<void> showWidgetSettingsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (ctx) => Consumer<WidgetProvider>(
          builder: (context, provider, child) {
            return AppGlassSheet(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppGlassSheet.headerRow(
                      title: const Text(
                        'Kustomisasi Widget',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppTheme.deepInk,
                        ),
                      ),
                      trailing: InkWell(
                        onTap: () => Navigator.pop(ctx),
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            'Selesai',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.electricCobalt,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Pilih 3 kategori favorit untuk akses cepat di widget',
                      style: TextStyle(color: AppTheme.slateText, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: List.generate(3, (i) {
                        final cat = provider.favoriteCategories[i];
                        final st = Constants.getCategoryStyle(cat);
                        return Expanded(
                          child: Container(
                            margin: EdgeInsets.only(
                              left: i == 0 ? 0 : 4,
                              right: i == 2 ? 0 : 4,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                HugeIcon(
                                  icon: st.hugeIcon,
                                  color: AppTheme.deepInk,
                                  size: 18,
                                  strokeWidth: 1.8,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  cat,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.deepInk,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    for (int index = 0; index < 3; index++) ...[
                      _WidgetSlotRow(
                        slotIndex: index,
                        category: provider.favoriteCategories[index],
                        onTap:
                            () => showCategoryPickerSheet(
                              context: context,
                              slotIndex: index,
                            ),
                      ),
                      if (index < 2) AppGlassSheet.hairlineDivider(),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
  );
}

class _WidgetSlotRow extends StatelessWidget {
  final int slotIndex;
  final String category;
  final VoidCallback onTap;

  const _WidgetSlotRow({
    required this.slotIndex,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(category);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: HugeIcon(
                  icon: style.hugeIcon,
                  color: AppTheme.deepInk,
                  size: 18,
                  strokeWidth: 1.8,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Slot ${slotIndex + 1}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slateText,
                    ),
                  ),
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepInk,
                    ),
                  ),
                ],
              ),
            ),
            const HugeIcon(
              icon: HugeIcons.strokeRoundedPencilEdit02,
              size: 16,
              color: AppTheme.slateText,
              strokeWidth: 1.8,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet grid kategori untuk mengisi slot favorit widget.
Future<void> showCategoryPickerSheet({
  required BuildContext context,
  required int slotIndex,
}) {
  final provider = context.read<WidgetProvider>();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (ctx) => AppGlassSheet(
          maxHeightFraction: 0.65,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppGlassSheet.headerRow(
                title: const Text(
                  'Pilih Kategori',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppTheme.deepInk,
                  ),
                ),
                trailing: Text(
                  'Slot ${slotIndex + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slateText,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: Constants.expenseCategories.length,
                  itemBuilder: (ctx, index) {
                    final cat = Constants.expenseCategories[index];
                    final style = Constants.getCategoryStyle(cat);
                    final isSelected =
                        provider.favoriteCategories[slotIndex] == cat;
                    return InkWell(
                      onTap: () {
                        provider.updateFavorite(slotIndex, cat);
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? AppTheme.electricCobalt.withValues(
                                    alpha: 0.14,
                                  )
                                  : Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(18),
                          border:
                              isSelected
                                  ? Border.all(
                                    color: AppTheme.electricCobalt,
                                    width: 1.5,
                                  )
                                  : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            HugeIcon(
                              icon: style.hugeIcon,
                              color:
                                  isSelected
                                      ? AppTheme.electricCobalt
                                      : AppTheme.deepInk,
                              size: 22,
                              strokeWidth: 1.8,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cat,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                color:
                                    isSelected
                                        ? AppTheme.electricCobalt
                                        : AppTheme.deepInk,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
  );
}
