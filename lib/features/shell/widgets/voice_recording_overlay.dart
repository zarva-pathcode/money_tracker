import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Overlay fullscreen bergaya Deep Ink Frosted Glass saat merekam suara (STT).
class VoiceRecordingOverlay extends StatelessWidget {
  final String liveText;
  final double soundLevel;
  final double cancelProgress;
  final bool isCancelling;
  final AnimationController pulseController;
  final VoidCallback onDone;

  const VoiceRecordingOverlay({
    super.key,
    required this.liveText,
    this.soundLevel = 0,
    required this.cancelProgress,
    required this.isCancelling,
    required this.pulseController,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          color: AppTheme.deepInk.withValues(alpha: 0.88),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Badge status mendengarkan
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.redDanger.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.redDanger.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RepaintBoundary(
                        child:
                            AppMotion.shouldReduceMotion(context)
                                ? Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.redDanger,
                                    shape: BoxShape.circle,
                                  ),
                                )
                                : AnimatedBuilder(
                                  animation: pulseController,
                                  builder: (_, child) {
                                    final scale =
                                        0.9 + (pulseController.value * 0.25);
                                    return Transform.scale(
                                      scale: scale,
                                      child: child,
                                    );
                                  },
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.redDanger,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'Mendengarkan...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _VoiceSoundLevelIndicator(
                        key: const Key('voice_sound_level'),
                        level: soundLevel,
                        reduceMotion: AppMotion.shouldReduceMotion(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Kartu transkrip live kaca
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.20),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Transkrip Langsung',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.60),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        liveText.isEmpty
                            ? 'Contoh: "Kopi susu 25rb dan parkir 5rb"'
                            : '"$liveText"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.38,
                          color:
                              liveText.isEmpty
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : AppTheme.white,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: onDone,
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Selesai & Simpan'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.electricCobalt,
                            foregroundColor: AppTheme.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),

                // Zona batal geser ke atas (diisolasi agar tidak re-blur fullscreen)
                RepaintBoundary(
                  child: AnimatedContainer(
                    duration: AppMotion.resolveDuration(
                      context,
                      AppMotion.fast,
                    ),
                    curve: AppMotion.standard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isCancelling
                              ? AppTheme.redDanger
                              : AppTheme.redDanger.withValues(
                                alpha: 0.16 + cancelProgress * 0.45,
                              ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppTheme.redDanger.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCancelling
                              ? Icons.close_rounded
                              : Icons.keyboard_arrow_up_rounded,
                          color:
                              isCancelling
                                  ? AppTheme.white
                                  : const Color(0xFFFCA5A5),
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            isCancelling
                                ? 'Lepas untuk membatalkan'
                                : 'Geser ke atas untuk batal',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color:
                                  isCancelling
                                      ? AppTheme.white
                                      : const Color(0xFFFCA5A5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 140,
                  height: 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: cancelProgress,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isCancelling ? AppTheme.redDanger : Colors.white54,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 84),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Indikator visual level suara; statis saat reduce motion aktif.
class _VoiceSoundLevelIndicator extends StatelessWidget {
  const _VoiceSoundLevelIndicator({
    super.key,
    required this.level,
    required this.reduceMotion,
  });

  final double level;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final safeLevel =
        reduceMotion || !level.isFinite
            ? 0.0
            : level.clamp(0.0, 1.0).toDouble();
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 90);

    return Semantics(
      label: 'Level suara mikrofon',
      child: SizedBox(
        width: 22,
        height: 18,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(3, (index) {
            final base = 4.0 + (index * 2);
            final height =
                reduceMotion ? base + 2 : base + (safeLevel * (8 - index));
            final color = AppTheme.white.withValues(
              alpha: reduceMotion ? 0.65 : 0.45 + (safeLevel * 0.55),
            );
            return AnimatedContainer(
              duration: duration,
              width: 4,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Overlay loading saat parsing STT + menyimpan transaksi.
class VoiceProcessingOverlay extends StatelessWidget {
  const VoiceProcessingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            color: AppTheme.deepInk.withValues(alpha: 0.65),
            child: Center(
              child: RepaintBoundary(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 28,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.white,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.deepInk.withValues(alpha: 0.18),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.5,
                          color: AppTheme.electricCobalt,
                        ),
                      ),
                      SizedBox(height: 18),
                      Text(
                        'Memproses transaksi...',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.deepInk,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Harap tunggu sebentar',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
