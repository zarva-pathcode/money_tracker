import 'package:flutter/material.dart';

/// Pemilih tahun laporan: tombol prev/next + tombol cepat "Tahun Ini".
class ReportYearPicker extends StatelessWidget {
  final int selectedYear;
  final ValueChanged<int> onChanged;

  const ReportYearPicker({
    super.key,
    required this.selectedYear,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    final isCurrentYear = selectedYear == now;
    final primary = Theme.of(context).primaryColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Tombol tahun sebelumnya
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: selectedYear > 2020
                ? () => onChanged(selectedYear - 1)
                : null,
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'Tahun Laporan',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                const SizedBox(height: 2),
                Text(
                  '$selectedYear',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                    color: Colors.black87,
                  ),
                ),
                // Tombol cepat kembali ke tahun berjalan
                if (!isCurrentYear) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => onChanged(now),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Tahun Ini',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Tombol tahun berikutnya
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: selectedYear < now
                ? () => onChanged(selectedYear + 1)
                : null,
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey[100],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
