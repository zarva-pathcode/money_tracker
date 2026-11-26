import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Center Elevated Halo Voice FAB (Varian A):
/// tap = buka sheet tambah transaksi, tahan (long-press) = mulai rekam suara,
/// geser ke atas (>= 80px) = batalkan.
class VoiceFab extends StatefulWidget {
  final bool isRecording;
  final VoidCallback onTap;
  final VoidCallback onRecordStart;
  final ValueChanged<bool> onRecordEnd;
  final void Function(double progress, bool isCancelling) onCancelStateChanged;

  const VoiceFab({
    super.key,
    required this.isRecording,
    required this.onTap,
    required this.onRecordStart,
    required this.onRecordEnd,
    required this.onCancelStateChanged,
  });

  @override
  State<VoiceFab> createState() => _VoiceFabState();
}

class _VoiceFabState extends State<VoiceFab> {
  double? _dragStartY;
  double _cancelProgress = 0;
  bool _isCancelling = false;

  void _resetDrag() {
    _dragStartY = null;
    _cancelProgress = 0;
    _isCancelling = false;
    widget.onCancelStateChanged(0, false);
  }

  @override
  Widget build(BuildContext context) {
    final orbColor =
        widget.isRecording ? AppTheme.redDanger : AppTheme.electricCobalt;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPressStart: (details) {
        _dragStartY = details.globalPosition.dy;
        _cancelProgress = 0;
        _isCancelling = false;
        widget.onCancelStateChanged(0, false);
        widget.onRecordStart();
      },
      onLongPressMoveUpdate: (details) {
        if (_dragStartY == null) return;
        final dy = _dragStartY! - details.globalPosition.dy;
        final progress = (dy / 80).clamp(0.0, 1.0);
        if (progress != _cancelProgress ||
            (progress >= 1.0) != _isCancelling) {
          _cancelProgress = progress;
          _isCancelling = progress >= 1.0;
          widget.onCancelStateChanged(_cancelProgress, _isCancelling);
        }
      },
      onLongPressEnd: (_) {
        final cancelled = _isCancelling;
        _resetDrag();
        widget.onRecordEnd(cancelled);
      },
      onLongPressCancel: () {
        _resetDrag();
        widget.onRecordEnd(true);
      },
      child: SizedBox(
        width: 72,
        height: 72,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Outer Luminous Halo Ring
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: widget.isRecording ? 72 : 68,
              height: widget.isRecording ? 72 : 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: orbColor.withValues(alpha: 0.20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.90),
                  width: 1.5,
                ),
              ),
            ),
            // Inner Loud Orb
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: widget.isRecording ? 64 : 60,
              height: widget.isRecording ? 64 : 60,
              decoration: BoxDecoration(
                color: orbColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: orbColor.withValues(alpha: 0.36),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Center(
                child: widget.isRecording
                    ? const Icon(
                        Icons.stop_rounded,
                        color: AppTheme.white,
                        size: 26,
                      )
                    : const FaIcon(
                        FontAwesomeIcons.plus,
                        size: 22,
                        color: AppTheme.white,
                      ),
              ),
            ),
            // Micro Mic Affordance Badge
            if (!widget.isRecording)
              Positioned(
                right: 3,
                bottom: 3,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppTheme.deepInk,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.deepInk.withValues(alpha: 0.22),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.mic_rounded,
                      color: AppTheme.white,
                      size: 11,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
