import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Bottom sheet pilihan format ekspor (JSON / CSV / PDF) bergaya Floating Frosted Glass (Sheet 18).
Future<void> showExportOptionsSheet({
  required BuildContext context,
  required VoidCallback onExportJson,
  required VoidCallback onExportCsv,
  required VoidCallback onExportPdf,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    isScrollControlled: true,
    useSafeArea: true,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (ctx) => AppGlassSheet(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppGlassSheet.headerRow(
                  title: const Text(
                    'Ekspor Data',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepInk,
                    ),
                  ),
                  trailing: const Text(
                    'Pilih format',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.slateText,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _OpenFormatRow(
                  icon: HugeIcons.strokeRoundedCode,
                  title: 'Cadangan Penuh (JSON)',
                  subtitle: 'Bisa dipulihkan kembali',
                  tag: 'Backup',
                  accentTag: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    onExportJson();
                  },
                ),
                AppGlassSheet.hairlineDivider(),
                _OpenFormatRow(
                  icon: HugeIcons.strokeRoundedTable01,
                  title: 'Spreadsheet (CSV)',
                  subtitle: 'Siap dibuka di Excel & Sheets',
                  tag: 'Tabel',
                  onTap: () {
                    Navigator.pop(ctx);
                    onExportCsv();
                  },
                ),
                AppGlassSheet.hairlineDivider(),
                _OpenFormatRow(
                  icon: HugeIcons.strokeRoundedFile01,
                  title: 'Laporan PDF',
                  subtitle: 'Ringkasan bulanan siap cetak',
                  tag: 'Cetak',
                  onTap: () {
                    Navigator.pop(ctx);
                    onExportPdf();
                  },
                ),
              ],
            ),
          ),
        ),
  );
}

/// Bottom sheet pilihan sumber impor (JSON / CSV) bergaya Floating Frosted Glass.
Future<void> showImportOptionsSheet({
  required BuildContext context,
  required VoidCallback onImportJson,
  required VoidCallback onImportCsv,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    isScrollControlled: true,
    useSafeArea: true,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (ctx) => AppGlassSheet(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppGlassSheet.headerRow(
                  title: const Text(
                    'Impor Data',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepInk,
                    ),
                  ),
                  trailing: const Text(
                    'Pulihkan file',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.slateText,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _OpenFormatRow(
                  icon: HugeIcons.strokeRoundedCode,
                  title: 'Dari File JSON',
                  subtitle: 'Restore backup standar aplikasi',
                  tag: 'JSON',
                  accentTag: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    onImportJson();
                  },
                ),
                AppGlassSheet.hairlineDivider(),
                _OpenFormatRow(
                  icon: HugeIcons.strokeRoundedTable01,
                  title: 'Dari File CSV',
                  subtitle: 'Impor data dari Excel / Sheets',
                  tag: 'CSV',
                  onTap: () {
                    Navigator.pop(ctx);
                    onImportCsv();
                  },
                ),
              ],
            ),
          ),
        ),
  );
}

class _OpenFormatRow extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String title;
  final String subtitle;
  final String tag;
  final bool accentTag;
  final VoidCallback onTap;

  const _OpenFormatRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tag,
    this.accentTag = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.deepInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slateText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              tag,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: accentTag ? AppTheme.electricCobalt : AppTheme.slateText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
