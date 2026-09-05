import 'package:flutter/material.dart';

/// Badge pill status akurasi AI: hijau (total terdeteksi),
/// kuning (teks terbaca tanpa total), merah (gagal/perlu cek).
class ScanConfidenceBadge extends StatelessWidget {
  final bool hasError;
  final bool hasTotal;
  final bool hasText;

  const ScanConfidenceBadge({
    super.key,
    required this.hasError,
    required this.hasTotal,
    required this.hasText,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    IconData icon;

    if (!hasError && hasTotal) {
      color = Colors.green.shade700;
      label = "Akurasi Tinggi";
      icon = Icons.check_circle_rounded;
    } else if (hasText && !hasTotal) {
      color = Colors.orange.shade800;
      label = "Akurasi Sedang";
      icon = Icons.warning_amber_rounded;
    } else {
      color = Colors.red.shade700;
      label = "Perlu Dicek";
      icon = Icons.error_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
