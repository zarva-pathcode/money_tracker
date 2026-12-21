import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/features/ai/widgets/ai_quota_ring_badge.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/ai_gateway_config.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

/// Membuka bottom sheet kaca berisi status teknis dan grafik kuota harian AI.
Future<void> showAiQuotaStatusSheet(
  BuildContext context, {
  required bool isGatewayConfigured,
  VoidCallback? onOpenByok,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder:
        (sheetContext) => _AiQuotaStatusSheet(
          isGatewayConfigured: isGatewayConfigured,
          onOpenByok: onOpenByok,
        ),
  );
}

class _AiQuotaStatusSheet extends StatelessWidget {
  const _AiQuotaStatusSheet({
    required this.isGatewayConfigured,
    this.onOpenByok,
  });

  final bool isGatewayConfigured;
  final VoidCallback? onOpenByok;

  String _formatQuotaLabel(int? quota) {
    if (quota == null) return 'Belum dipakai hari ini';
    if (quota == 0) return 'Habis (reset besok)';
    return '$quota tersisa';
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final byok = context.watch<ByokProvider>();

    final chatVisual = AiQuotaVisualState.resolve(
      isByok: byok.isActive,
      remainingQuota: settings.lastKnownChatQuota,
      quotaLimit: settings.lastKnownChatQuotaLimit,
      referenceMax: settings.chatQuotaReferenceMax,
    );
    final ocrVisual = AiQuotaVisualState.resolve(
      isByok: false,
      remainingQuota: settings.lastKnownOcrQuota,
      referenceMax: AiGatewayConfig.defaultDailyChatQuota,
    );

    final (statusLabel, statusBg, statusFg) =
        byok.isActive
            ? ('BYOK Aktif', AppTheme.emeraldTint, AppTheme.emeraldPositive)
            : isGatewayConfigured
            ? (
              'Gateway Terhubung',
              AppTheme.cobaltTint,
              AppTheme.electricCobalt,
            )
            : ('Mode Lokal', AppTheme.trackNeutral, AppTheme.slateText);

    return AppGlassSheet(
      maxHeightFraction: 0.86,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppGlassSheet.headerRow(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Status & Kuota AI',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusFg,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              trailing: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.slateText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _QuotaMetricCard(
              key: const Key('settings_quota_chat_card'),
              icon: HugeIcons.strokeRoundedBubbleChat,
              title: 'Asisten Chat',
              valueText:
                  byok.isActive
                      ? 'Dilewati (BYOK)'
                      : _formatQuotaLabel(settings.lastKnownChatQuota),
              visual: chatVisual,
              footnote:
                  !byok.isActive && settings.lastKnownChatQuotaLimit != null
                      ? 'Dari batas harian ${settings.lastKnownChatQuotaLimit} permintaan'
                      : null,
            ),
            const SizedBox(height: 10),
            _QuotaMetricCard(
              key: const Key('settings_quota_ocr_card'),
              icon: HugeIcons.strokeRoundedScan,
              title: 'Scan Struk AI',
              valueText: _formatQuotaLabel(settings.lastKnownOcrQuota),
              visual: ocrVisual,
              footnote:
                  settings.ocrOfflineOnly
                      ? 'Mode Scan Offline Saja sedang aktif (MLKit lokal).'
                      : null,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.white.withValues(alpha: 0.64),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.white.withValues(alpha: 0.88),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TechnicalInfoRow(
                    label: 'Gateway AI',
                    value:
                        isGatewayConfigured
                            ? 'Terhubung'
                            : 'Belum dikonfigurasi',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: AppGlassSheet.hairlineDivider(),
                  ),
                  _TechnicalInfoRow(
                    label: 'Kunci API Pribadi',
                    value: byok.isActive ? byok.statusLabel : 'Default Aplikasi',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: AppGlassSheet.hairlineDivider(),
                  ),
                  _TechnicalInfoRow(
                    label: 'Mode Scan Struk',
                    value:
                        settings.ocrOfflineOnly
                            ? 'Offline Saja'
                            : 'AI + Fallback Lokal',
                  ),
                ],
              ),
            ),
            if (onOpenByok != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('settings_quota_manage_byok_button'),
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpenByok!();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.deepInk,
                  foregroundColor: AppTheme.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  byok.isActive
                      ? 'Kelola Kunci API Pribadi'
                      : 'Atur Kunci API Pribadi (BYOK)',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Kuota chat dan scan dihitung terpisah per hari dari respons server terakhir.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuotaMetricCard extends StatelessWidget {
  const _QuotaMetricCard({
    super.key,
    required this.icon,
    required this.title,
    required this.valueText,
    required this.visual,
    this.footnote,
  });

  final List<List<dynamic>> icon;
  final String title;
  final String valueText;
  final AiQuotaVisualState visual;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.white.withValues(alpha: 0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: visual.trackColor.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: HugeIcon(
                    icon: icon,
                    color: visual.accentColor,
                    size: 16,
                    strokeWidth: 1.8,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  valueText,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color:
                        visual.tone == AiQuotaTone.exhausted
                            ? AppTheme.redDanger
                            : AppTheme.deepInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: visual.trackColor,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: visual.progress),
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    widthFactor: value.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: visual.accentColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (footnote != null) ...[
            const SizedBox(height: 8),
            Text(
              footnote!,
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 11.5,
                height: 16 / 11.5,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TechnicalInfoRow extends StatelessWidget {
  const _TechnicalInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.slateText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              color: AppTheme.deepInk,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}
