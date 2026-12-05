import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:money_tracker/utils/constants.dart';

import 'scan_total_hero.dart';

/// Tampilan hasil scan: preview foto + total + detail terstruktur +
/// accordion OCR (hanya untuk hasil lokal) + tombol aksi.
class ScanResultView extends StatelessWidget {
  final File? image;
  final ReceiptOcrResult? result;
  final String? errorMessage;
  final double? detectedTotal;
  final ValueChanged<double> onAmountEdited;
  final ValueChanged<double?> onProceed;
  final VoidCallback onRescan;

  const ScanResultView({
    super.key,
    required this.image,
    required this.result,
    required this.errorMessage,
    required this.detectedTotal,
    required this.onAmountEdited,
    required this.onProceed,
    required this.onRescan,
  });

  @override
  Widget build(BuildContext context) {
    final rawOcrText = result?.rawOcrText?.trim() ?? '';
    final fallbackReason = result?.fallbackReason;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                // Scanner mengembalikan JPEG resolusi penuh; decode ulang
                // maksimal 1080px agar tidak hitam/OOM di Android.
                cacheWidth: 1080,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, error, stackTrace) {
                  AppLogger.warn('OCR', 'Preview struk gagal dimuat', error);
                  AppLogger.debug('OCR', stackTrace.toString());
                  return Container(
                    height: 200,
                    color: AppTheme.scaffoldBg,
                    child: const Center(child: Text('Gambar tidak tersedia')),
                  );
                },
              ),
            ),
          ).animate().fadeIn(duration: 350.ms, curve: Curves.easeOut),
        const SizedBox(height: 16),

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

        if (fallbackReason != null && fallbackReason.trim().isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.scaffoldBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.trackNeutral),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 16,
                  color: AppTheme.slateText,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    fallbackReason,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.slateText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        ScanTotalHero(
          detectedTotal: detectedTotal,
          merchant: result?.merchant,
          hasError: errorMessage != null,
          hasText: rawOcrText.isNotEmpty,
          onAmountEdited: onAmountEdited,
        ),
        const SizedBox(height: 20),

        if (_hasStructuredDetails(result)) ...[
          _ReceiptDetails(result: result!),
          const SizedBox(height: 20),
        ],

        if (detectedTotal != null)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => onProceed(detectedTotal),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.electricCobalt,
                foregroundColor: AppTheme.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
                elevation: 0,
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_rounded, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Gunakan & Lanjut',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (detectedTotal != null) const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, constraints) {
            final scaled = MediaQuery.textScalerOf(context).scale(14);
            final stack = constraints.maxWidth < 340 || scaled > 20;
            final rescan = _SecondaryButton(
              icon: Icons.refresh_rounded,
              label: 'Scan Ulang',
              onPressed: onRescan,
            );
            final manual = _SecondaryButton(
              icon: Icons.edit_note_rounded,
              label: 'Isi Manual',
              onPressed: () => onProceed(null),
              muted: true,
            );
            if (stack) {
              return Column(
                children: [
                  SizedBox(width: double.infinity, child: rescan),
                  const SizedBox(height: 10),
                  SizedBox(width: double.infinity, child: manual),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: rescan),
                const SizedBox(width: 12),
                Expanded(child: manual),
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        if (rawOcrText.isNotEmpty)
          GlassCard(
            padding: EdgeInsets.zero,
            borderRadius: 20,
            child: Material(
              type: MaterialType.transparency,
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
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
          ),
        if (rawOcrText.isNotEmpty) const SizedBox(height: 16),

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

  static bool _hasStructuredDetails(ReceiptOcrResult? result) {
    if (result == null) return false;
    return result.date != null ||
        result.category != null ||
        result.confidence != null ||
        result.items.isNotEmpty;
  }
}

class _ReceiptDetails extends StatelessWidget {
  const _ReceiptDetails({required this.result});

  final ReceiptOcrResult result;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final items = result.items.take(5).toList();
    final remaining = result.items.length - items.length;

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (result.date != null)
                _MetaPill(
                  icon: Icons.calendar_today_rounded,
                  label: _formatDate(result.date!),
                ),
              if (result.category != null)
                _MetaPill(
                  icon: Icons.category_outlined,
                  label: result.category!,
                ),
              if (result.confidence != null)
                _MetaPill(
                  icon: Icons.verified_outlined,
                  label: 'Keyakinan ${result.confidence}',
                ),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Rincian Item',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.deepInk,
              ),
            ),
            const SizedBox(height: 6),
            for (final item in items) ...[
              const Divider(height: 18, color: AppTheme.trackNeutral),
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepInk,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${item.qty} × ${currency.format(item.price)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.slateText,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
            if (remaining > 0) ...[
              const SizedBox(height: 8),
              Text(
                '+$remaining item lainnya',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  static String _formatDate(DateTime date) {
    final month = Constants.months[date.month - 1];
    return '${date.day} $month ${date.year}';
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppTheme.slateText),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.deepInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.muted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: const BorderSide(color: AppTheme.trackNeutral),
        foregroundColor: muted ? AppTheme.slateText : AppTheme.deepInk,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: muted ? FontWeight.w600 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
