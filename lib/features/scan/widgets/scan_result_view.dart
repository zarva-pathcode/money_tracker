import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu preview foto struk
        if (image != null)
          GlassCard(
            padding: const EdgeInsets.all(6),
            borderRadius: 22,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(
                image!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 200,
                  color: AppTheme.scaffoldBg,
                  child: const Center(child: Text('Gambar tidak tersedia')),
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
              color: AppTheme.amberTint,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.amberWarning.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.amberWarning,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.deepInk,
                    ),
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
                'Gunakan & Lanjut',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.electricCobalt,
                foregroundColor: AppTheme.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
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
                label: const Text('Scan Ulang'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  side: const BorderSide(color: AppTheme.trackNeutral),
                  foregroundColor: AppTheme.deepInk,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onProceed(null),
                icon: const Icon(
                  Icons.edit_note_rounded,
                  size: 18,
                  color: AppTheme.slateText,
                ),
                label: const Text(
                  'Isi Manual',
                  style: TextStyle(
                    color: AppTheme.slateText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  side: const BorderSide(color: AppTheme.trackNeutral),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Accordion teks OCR mentah
        if (rawOcrText.isNotEmpty)
          GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: 20,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                title: const Text(
                  'Teks OCR Mentah',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.deepInk,
                  ),
                ),
                subtitle: const Text(
                  'Ketuk untuk memeriksa detail barang',
                  style: TextStyle(fontSize: 11, color: AppTheme.mutedText),
                ),
                children: [
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.scaffoldBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SelectableText(
                      rawOcrText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                        color: AppTheme.deepInk,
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
            color: AppTheme.cobaltTint,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.electricCobalt.withValues(alpha: 0.18),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 18,
                color: AppTheme.electricCobalt,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Struk thermal yang sudah lama atau kusut sulit terbaca. '
                  'Gunakan pencahayaan cukup dan posisi struk rata untuk hasil terbaik.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.electricCobalt,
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
