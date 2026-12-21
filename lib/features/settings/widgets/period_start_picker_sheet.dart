import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/period_helper.dart';

/// Bottom sheet pemilih tanggal mulai periode bergaya Floating Frosted Glass (Sheet 17).
Future<void> showPeriodStartPickerSheet(BuildContext context) {
  final settingsProvider = context.read<SettingsProvider>();
  int selectedDay = settingsProvider.periodStartDay;

  return showModalBottomSheet(
    context: context,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    isScrollControlled: true,
    useSafeArea: true,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (ctx) => StatefulBuilder(
          builder: (context, setSheetState) {
            final rangePreview =
                selectedDay == 1
                    ? '1 - Akhir bulan'
                    : PeriodHelper.formatPeriodRange(selectedDay);

            return AppGlassSheet(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppGlassSheet.headerRow(
                      title: const Text(
                        'Tanggal Gajian',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.deepInk,
                        ),
                      ),
                      trailing: Text(
                        rangePreview,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.electricCobalt,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Periode saldo dan anggaran dihitung mulai tanggal ini',
                      style: TextStyle(fontSize: 12, color: AppTheme.slateText),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        PeriodPresetChip(
                          label: 'Tgl 1',
                          day: 1,
                          selected: selectedDay,
                          onTap: () => setSheetState(() => selectedDay = 1),
                        ),
                        const SizedBox(width: 8),
                        PeriodPresetChip(
                          label: 'Tgl 25',
                          day: 25,
                          selected: selectedDay,
                          onTap: () => setSheetState(() => selectedDay = 25),
                        ),
                        const SizedBox(width: 8),
                        PeriodPresetChip(
                          label: 'Tgl 28',
                          day: 28,
                          selected: selectedDay,
                          onTap: () => setSheetState(() => selectedDay = 28),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 148,
                      child: ListWheelScrollView.useDelegate(
                        itemExtent: 44,
                        diameterRatio: 2,
                        overAndUnderCenterOpacity: 0.35,
                        controller: FixedExtentScrollController(
                          initialItem: selectedDay - 1,
                        ),
                        onSelectedItemChanged: (index) {
                          setSheetState(() => selectedDay = index + 1);
                        },
                        childDelegate: ListWheelChildBuilderDelegate(
                          childCount: 31,
                          builder: (context, index) {
                            final day = index + 1;
                            final isSelected = day == selectedDay;
                            final label =
                                day == 1
                                    ? 'Tanggal 1 (Default)'
                                    : 'Tanggal $day';
                            return Container(
                              alignment: Alignment.center,
                              decoration:
                                  isSelected
                                      ? BoxDecoration(
                                        color: AppTheme.electricCobalt
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(14),
                                      )
                                      : null,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: isSelected ? 17 : 15,
                                  fontWeight:
                                      isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                  color:
                                      isSelected
                                          ? AppTheme.electricCobalt
                                          : AppTheme.slateText,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          await settingsProvider.setPeriodStartDay(selectedDay);
                          if (context.mounted) Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.electricCobalt,
                          foregroundColor: AppTheme.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Simpan Periode',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
  );
}

/// Chip preset tanggal (Tgl 1/25/28) di sheet periode.
class PeriodPresetChip extends StatelessWidget {
  final String label;
  final int day;
  final int selected;
  final VoidCallback onTap;

  const PeriodPresetChip({
    super.key,
    required this.label,
    required this.day,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == day;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color:
                isSelected
                    ? AppTheme.deepInk
                    : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? AppTheme.white : AppTheme.deepInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
