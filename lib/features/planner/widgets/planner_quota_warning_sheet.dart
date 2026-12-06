import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Aksi eksplisit yang dipilih user saat kuota AI habis atau koneksi gagal.
enum PlannerQuotaWarningAction { saveDraft, openByok, continueStandard }

/// Menampilkan peringatan eksplisit saat AI tidak tersedia (kuota habis/offline).
Future<PlannerQuotaWarningAction?> showPlannerQuotaWarningSheet(
  BuildContext context, {
  required bool isQuotaExhausted,
  String? detailMessage,
}) {
  return showModalBottomSheet<PlannerQuotaWarningAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppGlassSheet.barrierColor,
    builder:
        (sheetContext) => _PlannerQuotaWarningSheet(
          isQuotaExhausted: isQuotaExhausted,
          detailMessage: detailMessage,
        ),
  );
}

class _PlannerQuotaWarningSheet extends StatelessWidget {
  const _PlannerQuotaWarningSheet({
    required this.isQuotaExhausted,
    this.detailMessage,
  });

  final bool isQuotaExhausted;
  final String? detailMessage;

  @override
  Widget build(BuildContext context) {
    final title =
        isQuotaExhausted
            ? 'Kuota Harian AI Habis'
            : 'Asisten AI Sedang Tidak Terjangkau';
    final body =
        isQuotaExhausted
            ? 'Kuota harian AI aplikasi sudah habis. Pertanyaan pendalaman AI '
                'tidak tersedia saat ini, dan hasil tanpa AI akan bersifat '
                'generik/standar berdasarkan rumus arus kas.'
            : (detailMessage ??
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
            const SizedBox(height: 18),
            FilledButton(
              key: const Key('planner_warn_open_byok'),
              onPressed:
                  () => Navigator.of(
                    context,
                  ).pop(PlannerQuotaWarningAction.openByok),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.deepInk,
                foregroundColor: AppTheme.white,
                minimumSize: const Size.fromHeight(48),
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
                  () => Navigator.of(
                    context,
                  ).pop(PlannerQuotaWarningAction.saveDraft),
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
                  () => Navigator.of(
                    context,
                  ).pop(PlannerQuotaWarningAction.continueStandard),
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
