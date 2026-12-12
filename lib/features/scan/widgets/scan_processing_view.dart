import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'optical_receipt_overlay.dart';

/// Tampilan proses OCR bergaya Optical Studio: foto struk + boundingBox nyata
/// + kartu tahap pipeline + tombol Batal.
class ScanProcessingView extends StatelessWidget {
  final File? image;
  final ReceiptOcrPreview? preview;
  final OcrProcessingUpdate? progress;
  final int? compressedBytes;
  final Duration elapsed;
  final ValueListenable<Duration>? elapsedListenable;
  final bool isOfflineOnly;
  final VoidCallback? onCancel;

  const ScanProcessingView({
    super.key,
    this.image,
    this.preview,
    this.progress,
    this.compressedBytes,
    this.elapsed = Duration.zero,
    this.elapsedListenable,
    this.isOfflineOnly = false,
    this.onCancel,
  });

  String _stageTitle() {
    final stage = progress?.stage;
    return switch (stage) {
      OcrProcessingStage.optimizing => 'Mengoptimalkan gambar...',
      OcrProcessingStage.compressed => 'Menyiapkan data struk...',
      OcrProcessingStage.detectingText => 'Mendeteksi area teks...',
      OcrProcessingStage.analyzingCloud => 'Menganalisis item & total...',
      OcrProcessingStage.fallbackLocal =>
        isOfflineOnly
            ? 'Memindai di perangkat (offline)...'
            : 'Meningkatkan kontras (lokal)...',
      null => 'Menganalisis struk...',
    };
  }

  double _stageProgress() {
    return switch (progress?.stage) {
      OcrProcessingStage.optimizing => 0.25,
      OcrProcessingStage.compressed => 0.45,
      OcrProcessingStage.detectingText => 0.60,
      OcrProcessingStage.analyzingCloud => 0.78,
      OcrProcessingStage.fallbackLocal => 0.85,
      null => 0.20,
    };
  }

  String _formatElapsed(Duration d) {
    final sec = d.inMilliseconds / 1000.0;
    return '${sec.toStringAsFixed(1).replaceAll('.', ',')} dtk';
  }

  @override
  Widget build(BuildContext context) {
    final blockCount = preview?.boxes.length;
    final bytes = compressedBytes ?? progress?.compressedBytes;
    final usingLocal =
        isOfflineOnly || progress?.stage == OcrProcessingStage.fallbackLocal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(10),
          borderRadius: 24,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 360,
              color: const Color(0xFF1D2230),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (image != null)
                    Image.file(
                      image!,
                      fit: BoxFit.contain,
                      cacheWidth: 1080,
                      errorBuilder:
                          (_, __, ___) => const Center(
                            child: Text(
                              'Memproses struk...',
                              style: TextStyle(color: AppTheme.white),
                            ),
                          ),
                    ),
                  OpticalReceiptOverlay(preview: preview),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          key: const Key('ocr_stage_card'),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          borderRadius: 22,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppTheme.deepInk,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _stageTitle(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (elapsedListenable != null)
                    ValueListenableBuilder<Duration>(
                      valueListenable: elapsedListenable!,
                      builder: (context, value, _) {
                        return Text(
                          _formatElapsed(value),
                          key: const Key('ocr_elapsed_text'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.slateText,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        );
                      },
                    )
                  else
                    Text(
                      _formatElapsed(elapsed),
                      key: const Key('ocr_elapsed_text'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.slateText,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: _stageProgress()),
                  duration: AppMotion.resolveDuration(
                    context,
                    AppMotion.normal,
                  ),
                  curve: AppMotion.smoothOut,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value.clamp(0.0, 1.0),
                      minHeight: 4,
                      backgroundColor: AppTheme.deepInk.withValues(alpha: 0.08),
                      color: AppTheme.deepInk,
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (bytes != null && bytes > 0)
                    _TelemetryPill(label: '✓ ${(bytes / 1024).round()} KB'),
                  if (blockCount != null)
                    _TelemetryPill(label: '✓ $blockCount blok teks'),
                  _TelemetryPill(
                    label: usingLocal ? 'Lokal' : 'Cloud AI',
                    dark: true,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (onCancel != null) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              key: const Key('ocr_cancel_button'),
              onPressed: onCancel,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.72),
                foregroundColor: AppTheme.deepInk,
                side: BorderSide(
                  color: AppTheme.deepInk.withValues(alpha: 0.14),
                ),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Batalkan Scan',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TelemetryPill extends StatelessWidget {
  final String label;
  final bool dark;

  const _TelemetryPill({required this.label, this.dark = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: dark ? AppTheme.deepInk : AppTheme.scaffoldBg,
        borderRadius: BorderRadius.circular(999),
        border:
            dark
                ? null
                : Border.all(color: AppTheme.deepInk.withValues(alpha: 0.10)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: dark ? AppTheme.white : AppTheme.deepInk,
          fontFeatures: AppTheme.tabularFigures,
        ),
      ),
    );
  }
}
