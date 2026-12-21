import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Bottom sheet "Catat Baru" bergaya Floating Frosted Glass:
/// 2 kartu primer (Pengeluaran / Pemasukan) + 2 open rows (Scan Struk / Langganan Rutin).
Future<void> showAddTransactionSheet({
  required BuildContext context,
  required VoidCallback onSelectExpense,
  required VoidCallback onSelectIncome,
  required VoidCallback onScanReceipt,
  required VoidCallback onManageSubscription,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    isScrollControlled: true,
    useSafeArea: true,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder: (sheetContext) {
      void dismissThen(VoidCallback action) {
        Navigator.pop(sheetContext);
        action();
      }

      return AppGlassSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: const Text(
                'Catat Baru',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepInk,
                ),
              ),
              trailing: const Text(
                'Tahan + untuk suara',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.slateText,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AnimatedTap(
                    onTap: () => dismissThen(onSelectExpense),
                    child: Container(
                      height: 114,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.deepInk,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowUpRight01,
                            size: 20,
                            color: AppTheme.white,
                            strokeWidth: 2.0,
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pengeluaran',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.white,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Belanja, makan, tagihan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedTap(
                    onTap: () => dismissThen(onSelectIncome),
                    child: Container(
                      height: 114,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppTheme.white),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: AppTheme.emeraldTint,
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedArrowDownLeft01,
                                size: 17,
                                color: AppTheme.emeraldPositive,
                                strokeWidth: 2.0,
                              ),
                            ),
                          ),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pemasukan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.deepInk,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Gaji, bonus, transfer',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.slateText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _SecondaryActionRow(
              icon: HugeIcons.strokeRoundedScan,
              title: 'Scan Struk',
              subtitle: 'Baca total otomatis dari nota',
              onTap: () => dismissThen(onScanReceipt),
            ),
            AppGlassSheet.hairlineDivider(),
            _SecondaryActionRow(
              icon: HugeIcons.strokeRoundedRepeat,
              title: 'Langganan Rutin',
              subtitle: 'Kelola tagihan bulanan',
              onTap: () => dismissThen(onManageSubscription),
            ),
          ],
        ),
      );
    },
  );
}

class _SecondaryActionRow extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SecondaryActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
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
                  icon: icon,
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
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepInk,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slateText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.slateText,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
