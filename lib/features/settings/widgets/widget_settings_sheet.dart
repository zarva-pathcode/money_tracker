import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/widget_provider.dart';
import 'package:money_tracker/utils/constants.dart';

/// Bottom sheet kustomisasi widget: preview 3 slot favorit +
/// daftar slot yang membuka [showCategoryPickerSheet].
Future<void> showWidgetSettingsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Consumer<WidgetProvider>(
      builder: (context, provider, child) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const Text(
                    "Kustomisasi Widget",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
              const SizedBox(height: 8),
              Text(
                "Pilih 3 kategori favorit untuk akses cepat",
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
              const SizedBox(height: 20),
              // Mini preview
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: List.generate(3, (i) {
                    final cat = provider.favoriteCategories[i];
                    final st = Constants.getCategoryStyle(cat);
                    final col = st.color;
                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(
                            left: i == 0 ? 0 : 6, right: i == 2 ? 0 : 6),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: col.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: col.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          children: [
                            FaIcon(st.icon, color: col, size: 16),
                            const SizedBox(height: 4),
                            Text(cat,
                                style: TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.bold, color: col),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(3, (index) {
                final category = provider.favoriteCategories[index];
                final style = Constants.getCategoryStyle(category);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      tileColor: Colors.white,
                      leading: CircleAvatar(
                        backgroundColor: (style.color).withValues(alpha: 0.12),
                        child: FaIcon(
                          style.icon,
                          color: style.color,
                          size: 16,
                        ),
                      ),
                      title: Text(
                        "Slot ${index + 1}",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      subtitle: Text(
                        category,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      trailing: const FaIcon(
                        FontAwesomeIcons.pen,
                        size: 14,
                      ),
                      onTap: () => showCategoryPickerSheet(context: context, slotIndex: index),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Selesai",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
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
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.of(context).size.height * 0.6,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const Text(
            "Pilih Kategori",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text("Tap kategori untuk mengisi slot ${slotIndex + 1}",
              style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.85,
              ),
              itemCount: Constants.expenseCategories.length,
              itemBuilder: (ctx, index) {
                final cat = Constants.expenseCategories[index];
                final style = Constants.getCategoryStyle(cat);
                final isSelected = provider.favoriteCategories[slotIndex] == cat;
                final col = style.color;
                return InkWell(
                  onTap: () {
                    provider.updateFavorite(slotIndex, cat);
                    Navigator.pop(ctx);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? col.withValues(alpha: 0.12) : Colors.grey[50],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: isSelected ? col : Colors.grey.shade200,
                          width: isSelected ? 2 : 1),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: col.withValues(alpha: 0.12),
                          child: FaIcon(
                            style.icon,
                            color: col,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            cat,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? Colors.black87 : Colors.grey[700]),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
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
