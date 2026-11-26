import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';

/// Bottom sheet pemilih tanggal mulai periode (pay cycle):
/// info card + preset cepat (Tgl 1/25/28) + ListWheelScrollView 1-31.
Future<void> showPeriodStartPickerSheet(BuildContext context) {
  final settingsProvider = context.read<SettingsProvider>();
  final primary = Theme.of(context).primaryColor;
  int selectedDay = settingsProvider.periodStartDay;
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setSheetState) {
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
                    "Tanggal Mulai Periode",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Sesuaikan dengan tanggal gajian kamu agar saldo periode akurat",
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
              // Info card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primary.withValues(alpha: 0.12)),
                ),
                child: Row(
                  children: [
                    FaIcon(FontAwesomeIcons.circleInfo, size: 16, color: primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Periode berjalan dari tanggal ${selectedDay == 1 ? '1' : selectedDay} bulan ini hingga tanggal ${selectedDay == 1 ? 'akhir bulan' : '${selectedDay - 1} bulan depan'}. Saldo & anggaran akan mengikuti periode ini.",
                        style: TextStyle(fontSize: 12, height: 1.4, color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Quick presets
              Row(
                children: [
                  PeriodPresetChip(label: "Tgl 1", day: 1, selected: selectedDay, onTap: () => setSheetState(() => selectedDay = 1)),
                  const SizedBox(width: 8),
                  PeriodPresetChip(label: "Tgl 25", day: 25, selected: selectedDay, onTap: () => setSheetState(() => selectedDay = 25)),
                  const SizedBox(width: 8),
                  PeriodPresetChip(label: "Tgl 28", day: 28, selected: selectedDay, onTap: () => setSheetState(() => selectedDay = 28)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 150,
                child: ListWheelScrollView.useDelegate(
                  itemExtent: 44,
                  diameterRatio: 2,
                  overAndUnderCenterOpacity: 0.3,
                  controller: FixedExtentScrollController(initialItem: selectedDay - 1),
                  onSelectedItemChanged: (index) {
                    setSheetState(() => selectedDay = index + 1);
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    builder: (context, index) {
                      final day = index + 1;
                      final isSelected = day == selectedDay;
                      final label = day == 1 ? 'Tanggal 1 (Default)' : 'Tanggal $day';
                      return Container(
                        alignment: Alignment.center,
                        decoration: isSelected
                            ? BoxDecoration(
                                color: primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              )
                            : null,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: isSelected ? 17 : 15,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? primary : Colors.grey[600],
                          ),
                        ),
                      );
                    },
                    childCount: 31,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (selectedDay != 1)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setSheetState(() => selectedDay = 1);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "Reset Default",
                          style: TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  if (selectedDay != 1) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await settingsProvider.setPeriodStartDay(selectedDay);
                        if (context.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Simpan",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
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
    final primary = Theme.of(context).primaryColor;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? primary : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? primary : Colors.grey.shade200),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.grey[700])),
          ),
        ),
      ),
    );
  }
}
