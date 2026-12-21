import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/services/ai_gateway_config.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Status visual kuota AI untuk badge circular dan sheet detail linear.
enum AiQuotaTone { byok, standby, normal, warning, exhausted }

/// Ringkasan nilai dan warna grafik kuota AI yang sudah tervalidasi aman.
class AiQuotaVisualState {
  final AiQuotaTone tone;
  final double progress;
  final String compactLabel;
  final String statusTitle;
  final String statusSubtitle;
  final Color accentColor;
  final Color trackColor;
  final bool isByok;

  const AiQuotaVisualState({
    required this.tone,
    required this.progress,
    required this.compactLabel,
    required this.statusTitle,
    required this.statusSubtitle,
    required this.accentColor,
    required this.trackColor,
    required this.isByok,
  });

  /// Menghitung status grafik secara deterministik dan bebas pembagian nol.
  factory AiQuotaVisualState.resolve({
    required bool isByok,
    int? remainingQuota,
    int? quotaLimit,
    int? referenceMax,
  }) {
    if (isByok) {
      return const AiQuotaVisualState(
        tone: AiQuotaTone.byok,
        progress: 1.0,
        compactLabel: 'BYOK',
        statusTitle: 'API Key Pribadi aktif',
        statusSubtitle:
            'Permintaan memakai kunci API pribadimu tanpa memotong kuota harian aplikasi.',
        accentColor: AppTheme.emeraldPositive,
        trackColor: AppTheme.emeraldTint,
        isByok: true,
      );
    }

    if (remainingQuota == null) {
      return const AiQuotaVisualState(
        tone: AiQuotaTone.standby,
        progress: 1.0,
        compactLabel: 'Siap',
        statusTitle: 'Kuota AI harian siap dipakai',
        statusSubtitle:
            'Sisa kuota akan tampil otomatis setelah permintaan pertamamu hari ini.',
        accentColor: AppTheme.slateText,
        trackColor: AppTheme.trackNeutral,
        isByok: false,
      );
    }

    if (remainingQuota <= 0) {
      return const AiQuotaVisualState(
        tone: AiQuotaTone.exhausted,
        progress: 0.0,
        compactLabel: '0',
        statusTitle: 'Kuota AI harian habis',
        statusSubtitle:
            'Kuota akan reset otomatis besok, atau aktifkan Kunci API Pribadi (BYOK) di Pengaturan.',
        accentColor: AppTheme.redDanger,
        trackColor: AppTheme.redTint,
        isByok: false,
      );
    }

    final validLimit =
        quotaLimit != null && quotaLimit > 0 ? quotaLimit : null;
    final validRef =
        referenceMax != null && referenceMax > 0 ? referenceMax : null;
    final safeMax =
        validLimit != null
            ? math.max(validLimit, remainingQuota)
            : math.max(
              validRef ?? AiGatewayConfig.defaultDailyChatQuota,
              remainingQuota,
            );
    final rawRatio = (remainingQuota / safeMax).clamp(0.0, 1.0);
    final isWarning = rawRatio <= 0.25 || remainingQuota <= 2;

    return AiQuotaVisualState(
      tone: isWarning ? AiQuotaTone.warning : AiQuotaTone.normal,
      progress: rawRatio.isFinite ? rawRatio : 0.0,
      compactLabel:
          validLimit != null ? '$remainingQuota/$validLimit' : '$remainingQuota',
      statusTitle:
          validLimit != null
              ? 'Sisa kuota hari ini: $remainingQuota dari $validLimit'
              : 'Sisa kuota hari ini: $remainingQuota',
      statusSubtitle:
          isWarning
              ? 'Kuota mulai menipis. Reset otomatis setiap ganti hari.'
              : 'Reset otomatis setiap ganti hari.',
      accentColor: isWarning ? AppTheme.amberWarning : AppTheme.electricCobalt,
      trackColor: isWarning ? AppTheme.amberTint : AppTheme.trackNeutral,
      isByok: false,
    );
  }
}

/// Badge grafik circular ring untuk kuota AI di dalam composer dock.
class AiQuotaRingBadge extends StatelessWidget {
  final bool isByok;
  final int? remainingQuota;
  final int? quotaLimit;
  final int? quotaReferenceMax;

  const AiQuotaRingBadge({
    super.key,
    required this.isByok,
    this.remainingQuota,
    this.quotaLimit,
    this.quotaReferenceMax,
  });

  @override
  Widget build(BuildContext context) {
    final state = AiQuotaVisualState.resolve(
      isByok: isByok,
      remainingQuota: remainingQuota,
      quotaLimit: quotaLimit,
      referenceMax: quotaReferenceMax,
    );

    final textColor =
        state.tone == AiQuotaTone.exhausted
            ? AppTheme.redDanger
            : AppTheme.deepInk;

    return Semantics(
      button: true,
      label: state.statusTitle,
      hint: 'Ketuk untuk lihat detail kuota',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => showAiQuotaDetailSheet(context, state),
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.66),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: AppTheme.deepInk.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.isByok)
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: AppTheme.emeraldTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedKey01,
                        color: AppTheme.emeraldPositive,
                        size: 11,
                        strokeWidth: 2.0,
                      ),
                    ),
                  )
                else
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: state.progress),
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedProgress, _) {
                      return CustomPaint(
                        size: const Size.square(18),
                        painter: _QuotaRingPainter(
                          progress: animatedProgress,
                          accentColor: state.accentColor,
                          trackColor: state.trackColor,
                          isStandby: state.tone == AiQuotaTone.standby,
                        ),
                      );
                    },
                  ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    state.compactLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Membuka bottom sheet kaca berisi grafik linear progress bar kuota AI.
Future<void> showAiQuotaDetailSheet(
  BuildContext context,
  AiQuotaVisualState state,
) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    isScrollControlled: true,
    useSafeArea: true,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder: (sheetContext) {
      final badgeLabel = switch (state.tone) {
        AiQuotaTone.byok => 'BYOK Aktif',
        AiQuotaTone.standby => 'Siap',
        AiQuotaTone.normal => 'Tersedia',
        AiQuotaTone.warning => 'Menipis',
        AiQuotaTone.exhausted => 'Habis',
      };
      final badgeBg = switch (state.tone) {
        AiQuotaTone.byok => AppTheme.emeraldTint,
        AiQuotaTone.standby => AppTheme.trackNeutral,
        AiQuotaTone.normal => AppTheme.cobaltTint,
        AiQuotaTone.warning => AppTheme.amberTint,
        AiQuotaTone.exhausted => AppTheme.redTint,
      };

      return AppGlassSheet(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppGlassSheet.headerRow(
                title: const Text(
                  'Kuota Asisten AI',
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text(
                    'Tutup',
                    style: TextStyle(
                      color: AppTheme.slateText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    state.statusTitle,
                    key: const Key('ai_quota_sheet_title'),
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        color: state.accentColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                key: const Key('ai_quota_linear_bar'),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 10,
                  color: state.trackColor,
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: state.progress),
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return FractionallySizedBox(
                        widthFactor: value.clamp(0.0, 1.0),
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: state.accentColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                state.statusSubtitle,
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 13,
                  height: 19 / 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Kunci API Pribadi (BYOK) dapat diatur kapan saja di Pengaturan > AI & Pemindai Struk.',
                style: TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 12,
                  height: 17 / 12,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _QuotaRingPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color trackColor;
  final bool isStandby;

  const _QuotaRingPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
    required this.isStandby,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 2.6;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    final trackPaint =
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);

    if (progress <= 0) return;

    final activePaint =
        Paint()
          ..color =
              isStandby ? accentColor.withValues(alpha: 0.45) : accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;

    final sweep = (math.pi * 2) * progress.clamp(0.0, 1.0);
    canvas.drawArc(arcRect, -math.pi / 2, sweep, false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _QuotaRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.isStandby != isStandby;
  }
}
