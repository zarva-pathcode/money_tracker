import 'dart:ui';
import 'package:flutter/material.dart';

/// Overlay fullscreen saat merekam suara (STT).
///
/// Murni presentasional: semua status recording dikelola MainScreen,
/// widget ini hanya menerima nilai + [pulseController] untuk animasi mic.
class VoiceRecordingOverlay extends StatelessWidget {
  final String liveText;
  final double cancelProgress;
  final bool isCancelling;
  final AnimationController pulseController;
  final VoidCallback onDone;

  const VoiceRecordingOverlay({
    super.key,
    required this.liveText,
    required this.cancelProgress,
    required this.isCancelling,
    required this.pulseController,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Recording card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: pulseController,
                        builder: (context, child) {
                          final scale = 1.0 + (pulseController.value * 0.15);
                          return Transform.scale(
                            scale: scale,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha:
                                  0.9 - (pulseController.value * 0.3),
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.mic,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Merekam...',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxHeight: 120),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            liveText.isEmpty
                                ? 'Belum ada suara terdeteksi...'
                                : liveText,
                            style: TextStyle(
                              fontSize: 14,
                              color:
                                  liveText.isEmpty
                                      ? Colors.grey[400]
                                      : Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: onDone,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF10375C),
                            side: const BorderSide(
                              color: Color(0xFF10375C),
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Selesai',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Boundary indicator
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_upward,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Geser ke atas untuk batalkan',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_upward,
                      size: 12,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 40,
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Cancel zone
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: isCancelling ? 200 : 180,
                  height: isCancelling ? 64 : 56,
                  decoration: BoxDecoration(
                    color:
                        isCancelling
                            ? Colors.red.withValues(alpha: 0.9)
                            : Colors.white.withValues(alpha:
                              0.15 + cancelProgress * 0.5,
                            ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color:
                          isCancelling
                              ? Colors.red[300]!
                              : Colors.white.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isCancelling ? Icons.cancel : Icons.keyboard_arrow_up,
                        color: isCancelling ? Colors.white : Colors.white70,
                        size: 28,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isCancelling ? 'Lepaskan!' : 'Geser ke sini',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isCancelling ? Colors.white : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Progress bar
                SizedBox(
                  width: 120,
                  height: 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: cancelProgress,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isCancelling ? Colors.red[300]! : Colors.white54,
                      ),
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

/// Overlay loading saat parsing STT + menyimpan transaksi.
///
/// Menjembatani jeda milidetik antara overlay rekaman dan snackbar hasil.
class VoiceProcessingOverlay extends StatelessWidget {
  const VoiceProcessingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black54,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
            child: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 48,
                      height: 48,
                      child: CircularProgressIndicator(
                        strokeWidth: 4,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Memproses transaksi...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Harap tunggu sebentar',
                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
