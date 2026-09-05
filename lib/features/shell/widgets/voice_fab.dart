import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// FAB tengah dengan gesture voice: tap = buka sheet tambah transaksi,
/// tahan (long-press) = mulai rekam, geser ke atas = batalkan.
///
/// Matematika gesture dikelola internal; progres drag diteruskan ke
/// MainScreen via [onCancelStateChanged] agar overlay rekaman ikut
/// menampilkan zona batal + progress bar. Hasil akhir via [onRecordEnd].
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
    return GestureDetector(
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
      child: FloatingActionButton(
        heroTag: null,
        onPressed: null,
        backgroundColor:
            widget.isRecording ? Colors.red : Theme.of(context).primaryColor,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: widget.isRecording
            ? const Icon(Icons.stop, color: Colors.white, size: 24)
            : const FaIcon(FontAwesomeIcons.plus, size: 24, color: Colors.white),
      ),
    );
  }
}
