import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/scan_total_hero.dart';

/// Tampilan hasil scan: preview foto + hero total + tombol aksi +
/// accordion OCR + kartu tips.
class ScanResultView extends StatelessWidget {
  final File? image;
  final String? errorMessage;
  final double? detectedTotal;
  final String? merchant;
  final String rawOcrText;
  final ValueChanged<double> onAmountEdited;
  final ValueChanged<double?> onProceed;
  final VoidCallback onRescan;

  const ScanResultView({
    super.key,
    required this.image,
    required this.errorMessage,
    required this.detectedTotal,
    required this.merchant,
    required this.rawOcrText,
    required this.onAmountEdited,
    required this.onProceed,
    required this.onRescan,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu preview foto struk
        if (image != null)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.file(
                image!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 200,
                  color: Colors.grey[200],
                  child: const Center(child: Text("Gambar tidak tersedia")),
                ),
              ),
            ),
          )
              .animate()
              .fadeIn(duration: 350.ms, curve: Curves.easeOut),
        const SizedBox(height: 16),

        // Peringatan error (jika ada)
        if (errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Colors.orange[800],
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Kartu hero total + merchant
        ScanTotalHero(
          detectedTotal: detectedTotal,
          merchant: merchant,
          hasError: errorMessage != null,
          hasText: rawOcrText.isNotEmpty,
          onAmountEdited: onAmountEdited,
        ),
        const SizedBox(height: 20),

        // Tombol utama: gunakan & lanjut
        if (detectedTotal != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => onProceed(detectedTotal),
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text(
                "Gunakan & Lanjut",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
            ),
          ),
        if (detectedTotal != null) const SizedBox(height: 12),

        // Tombol sekunder berdampingan
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onRescan,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text("Scan Ulang"),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: BorderSide(color: Colors.grey.shade300),
                  foregroundColor: Colors.black87,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onProceed(null),
                icon: Icon(
                  Icons.edit_note_rounded,
                  size: 18,
                  color: Colors.grey[600],
                ),
                label: Text(
                  "Isi Manual",
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Accordion teks OCR mentah
        if (rawOcrText.isNotEmpty)
          Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: Colors.grey.shade200),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text(
                  "Teks OCR Mentah",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                subtitle: Text(
                  'Ketuk untuk memeriksa detail barang',
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SelectableText(
                      rawOcrText,
                      style: TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: Colors.grey[800],
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (rawOcrText.isNotEmpty) const SizedBox(height: 16),

        // Kartu tips
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.shade100),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 18,
                color: Colors.blue[700],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Struk thermal yang sudah lama atau kusut sulit terbaca. "
                  "Gunakan pencahayaan cukup dan posisi struk rata untuk hasil terbaik.",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue[800],
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
