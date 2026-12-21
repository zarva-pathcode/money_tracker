import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

class MonthPickerButton extends StatelessWidget {
  final MonthFilter selectedMonth;
  final int selectedYear;
  final Function(MonthFilter month, int year) onMonthChanged;
  final String? labelOverride;

  const MonthPickerButton({
    super.key,
    required this.selectedMonth,
    required this.selectedYear,
    required this.onMonthChanged,
    this.labelOverride,
  });

  void _showMonthPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      isScrollControlled: true,
      useSafeArea: true,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder: (context) {
        var sheetYear = selectedYear;
        return StatefulBuilder(
          builder:
              (context, setSheetState) => _MonthPickerSheet(
                selectedMonth: selectedMonth,
                selectedYear: sheetYear,
                onYearChanged: (year) => setSheetState(() => sheetYear = year),
                onMonthSelected: (filter, year) {
                  Navigator.pop(context);
                  if (filter != selectedMonth || year != selectedYear) {
                    onMonthChanged(filter, year);
                  }
                },
              ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String label;
    if (labelOverride != null) {
      label = labelOverride!;
    } else if (selectedMonth == MonthFilter.all) {
      label = 'Semua';
    } else {
      final fullName = Constants.months[selectedMonth.index];
      final shortName =
          fullName.length > 3 ? fullName.substring(0, 3) : fullName;
      label = "$shortName '${selectedYear.toString().substring(2)}";
    }

    return InkWell(
      onTap: () => _showMonthPicker(context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.white),
          boxShadow: [
            BoxShadow(
              color: AppTheme.deepInk.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.deepInk,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: AppTheme.slateText,
            ),
          ],
        ),
      ),
    );
  }
}

// --- BOTTOM SHEET PILIH PERIODE (DESAIN BARU) ---
class _MonthPickerSheet extends StatelessWidget {
  final MonthFilter selectedMonth;
  final int selectedYear;
  final ValueChanged<int> onYearChanged;
  final Function(MonthFilter, int) onMonthSelected;

  const _MonthPickerSheet({
    required this.selectedMonth,
    required this.selectedYear,
    required this.onYearChanged,
    required this.onMonthSelected,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final thisMonth = MonthFilter.values[now.month - 1];
    final lastMonthDate = DateTime(now.year, now.month - 1, 1);
    final lastMonth = MonthFilter.values[lastMonthDate.month - 1];
    final primary = AppTheme.electricCobalt;

    return AppGlassSheet(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Judul + navigasi tahun eksplisit
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Pilih Periode",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Tahun sebelumnya',
                        onPressed:
                            selectedYear > 2000
                                ? () => onYearChanged(selectedYear - 1)
                                : null,
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          size: 18,
                          color: primary,
                        ),
                      ),
                      Text(
                        "$selectedYear",
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Tahun berikutnya',
                        onPressed:
                            selectedYear < now.year
                                ? () => onYearChanged(selectedYear + 1)
                                : null,
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Pintasan cepat
            Row(
              children: [
                _buildShortcut(
                  context,
                  icon: FontAwesomeIcons.calendarDay,
                  label: 'Bulan Ini',
                  selected:
                      selectedMonth == thisMonth && selectedYear == now.year,
                  onTap: () => onMonthSelected(thisMonth, now.year),
                ),
                const SizedBox(width: 10),
                _buildShortcut(
                  context,
                  icon: FontAwesomeIcons.clockRotateLeft,
                  label: 'Bulan Lalu',
                  selected:
                      selectedMonth == lastMonth &&
                      selectedYear == lastMonthDate.year,
                  onTap: () => onMonthSelected(lastMonth, lastMonthDate.year),
                ),
                const SizedBox(width: 10),
                _buildShortcut(
                  context,
                  icon: FontAwesomeIcons.layerGroup,
                  label: 'Semua',
                  selected: selectedMonth == MonthFilter.all,
                  onTap: () => onMonthSelected(MonthFilter.all, selectedYear),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              "Bulan",
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[500],
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 1.7,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final monthEnum = MonthFilter.values[index];
                final isCurrent =
                    monthEnum == thisMonth && selectedYear == now.year;
                return _buildMonthTile(
                  context,
                  monthEnum,
                  isSelected: monthEnum == selectedMonth,
                  isCurrent: isCurrent,
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// Tombol pill pintasan cepat (Bulan Ini / Bulan Lalu / Semua).
  Widget _buildShortcut(
    BuildContext context, {
    required FaIconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final primary = Theme.of(context).primaryColor;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? primary.withValues(alpha: 0.1) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? primary : Colors.grey.shade300,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FaIcon(
                icon,
                size: 12,
                color: selected ? primary : Colors.grey[500],
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? primary : Colors.grey[700],
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tile bulan dalam grid: selected penuh warna, bulan berjalan ada titik.
  Widget _buildMonthTile(
    BuildContext context,
    MonthFilter month, {
    required bool isSelected,
    required bool isCurrent,
  }) {
    final primary = Theme.of(context).primaryColor;
    String shortName = Constants.months[month.index];
    if (shortName.length > 3) shortName = shortName.substring(0, 3);

    return InkWell(
      onTap: () => onMonthSelected(month, selectedYear),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.shade300,
          ),
          boxShadow:
              isSelected
                  ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                  : null,
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              shortName.toUpperCase(),
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            // Penanda titik hijau untuk bulan berjalan.
            if (isCurrent) ...[
              const SizedBox(height: 3),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.green[600],
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
