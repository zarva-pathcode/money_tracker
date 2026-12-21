import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Aksi eksplisit yang dipilih user saat kuota AI habis atau koneksi gagal.
enum PlannerQuotaWarningAction {
  retry,
  saveDraft,
  openByok,
  continueStandard,
}

/// Menampilkan peringatan eksplisit saat AI tidak tersedia (kuota habis/offline).
Future<PlannerQuotaWarningAction?> showPlannerQuotaWarningSheet(
  BuildContext context, {
  required bool isQuotaExhausted,
  String? detailMessage,
}) {
  return showModalBottomSheet<PlannerQuotaWarningAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (sheetContext) => _PlannerQuotaWarningSheet(
          isQuotaExhausted: isQuotaExhausted,
          detailMessage: detailMessage,
        ),
  );
}

class _PlannerQuotaWarningSheet extends StatefulWidget {
  const _PlannerQuotaWarningSheet({
    required this.isQuotaExhausted,
    this.detailMessage,
  });

  final bool isQuotaExhausted;
  final String? detailMessage;

  @override
  State<_PlannerQuotaWarningSheet> createState() =>
      _PlannerQuotaWarningSheetState();
}

class _PlannerQuotaWarningSheetState
    extends State<_PlannerQuotaWarningSheet> {
  bool _isHandling = false;

  void _choose(PlannerQuotaWarningAction action) {
    if (_isHandling) return;
    setState(() => _isHandling = true);
    Navigator.of(context).pop(action);
  }

  @override
  Widget build(BuildContext context) {
    final isQuotaExhausted = widget.isQuotaExhausted;
    final title =
        isQuotaExhausted
            ? 'Kuota Harian AI Habis'
            : 'Asisten AI Sedang Tidak Terjangkau';
    final body =
        isQuotaExhausted
            ? 'Kuota harian AI aplikasi sudah habis. Pertanyaan pendalaman AI '
                'tidak tersedia saat ini, dan hasil tanpa AI akan bersifat '
                'generik/standar berdasarkan rumus arus kas.'
            : (widget.detailMessage ??
                'Koneksi ke layanan AI gagal. Pertanyaan pendalaman AI tidak '
                    'tersedia, dan hasil tanpa AI akan bersifat generik/standar.');

    return AppGlassSheet(
      maxHeightFraction: 0.85,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppTheme.amberTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedAlert02,
                      color: AppTheme.amberWarning,
                      size: 20,
                      strokeWidth: 1.8,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        body,
                        style: const TextStyle(
                          color: AppTheme.slateText,
                          fontSize: 13,
                          height: 19 / 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.deepInk.withValues(alpha: 0.08),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ModeCompareRow(
                    label: 'Mode Standar',
                    detail: 'Offline · 100% presisi Rupiah tanpa personalisasi AI',
                    dotColor: AppTheme.slateText,
                  ),
                  SizedBox(height: 6),
                  _ModeCompareRow(
                    label: 'Mode AI / BYOK',
                    detail: 'Pertanyaan dinamis + strategi & narasi personal',
                    dotColor: AppTheme.electricCobalt,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('planner_warn_retry'),
              onPressed: _isHandling
                  ? null
                  : () => _choose(PlannerQuotaWarningAction.retry),
              icon:
                  _isHandling
                      ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.white,
                        ),
                      )
                      : const HugeIcon(
                        icon: HugeIcons.strokeRoundedRefresh01,
                        size: 16,
                        color: AppTheme.white,
                      ),
              label: const Text(
                'Coba Lagi',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.electricCobalt,
                foregroundColor: AppTheme.white,
                minimumSize: const Size.fromHeight(48),
                shape: const StadiumBorder(),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('planner_warn_open_byok'),
              onPressed:
                  _isHandling
                      ? null
                      : () => _choose(PlannerQuotaWarningAction.openByok),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepInk,
                minimumSize: const Size.fromHeight(46),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Pasang API Key Pribadi (BYOK)',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('planner_warn_save_draft'),
              onPressed:
                  _isHandling
                      ? null
                      : () => _choose(PlannerQuotaWarningAction.saveDraft),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepInk,
                minimumSize: const Size.fromHeight(46),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Simpan Draf & Lanjut Nanti',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              key: const Key('planner_warn_standard_mode'),
              onPressed:
                  _isHandling
                      ? null
                      : () => _choose(PlannerQuotaWarningAction.continueStandard),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.slateText,
                minimumSize: const Size.fromHeight(44),
              ),
              child: const Text(
                'Tetap Lanjut Mode Standar',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCompareRow extends StatelessWidget {
  const _ModeCompareRow({
    required this.label,
    required this.detail,
    required this.dotColor,
  });

  final String label;
  final String detail;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(text: detail),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
