import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'ai_thread_parts.dart';

/// State error/fallback: pesan ramah, catatan keamanan lokal, dan aksi.
class AiErrorView extends StatelessWidget {
  final String prompt;
  final AiChatError error;
  final List<AiChatMessage> previousMessages;
  final VoidCallback onRetry;
  final VoidCallback onOpenStatistics;
  final Widget? Function(AiChatMessage message, int index)? actionBuilder;

  const AiErrorView({
    super.key,
    required this.prompt,
    required this.error,
    this.previousMessages = const <AiChatMessage>[],
    required this.onRetry,
    required this.onOpenStatistics,
    this.actionBuilder,
  });

  bool get _canRetry {
    const networkOrServerCodes = <String>{
      'NETWORK_ERROR',
      'CLIENT_TIMEOUT',
      'GATEWAY_TIMEOUT',
      'SERVER_ERROR',
      'INTERNAL_ERROR',
      'UPSTREAM_ERROR',
      'UPSTREAM_RATE_LIMITED',
      'INVALID_RESPONSE',
      'DEVICE_ID_ERROR',
    };
    return error.retryable || networkOrServerCodes.contains(error.code);
  }

  @override
  Widget build(BuildContext context) {
    final retryNote =
        error.retryAfterSeconds == null
            ? null
            : 'Coba lagi dalam ±${error.retryAfterSeconds} detik.';

    return SingleChildScrollView(
      key: const ValueKey('ai_error_view'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < previousMessages.length; i++) ...[
            if (previousMessages[i].role == 'user')
              AiUserBubble(text: previousMessages[i].text)
            else
              AiPreviousReplyCard(
                message: previousMessages[i],
                actionWidget: actionBuilder?.call(previousMessages[i], i),
              ),
            const SizedBox(height: 16),
          ],
          AiUserBubble(text: prompt),
          const SizedBox(height: 16),
          AiCardSurface(
            fillColor: Colors.white.withValues(alpha: 0.74),
            borderColor: AppTheme.redDanger.withValues(alpha: 0.22),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppTheme.redTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedAlertCircle,
                          color: AppTheme.redDanger,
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
                            _titleFor(error.code),
                            style: const TextStyle(
                              color: AppTheme.deepInk,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            error.message,
                            style: const TextStyle(
                              color: AppTheme.slateText,
                              fontSize: 12,
                              height: 17 / 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Catatan keuangan lokalmu tetap aman dan tidak berubah. '
                  'Coba kirim ulang sebentar lagi atau pantau langsung di '
                  'halaman Statistik.',
                  style: TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 13.5,
                    height: 20 / 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (retryNote != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    retryNote,
                    style: const TextStyle(
                      color: AppTheme.redDanger,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (_canRetry)
                      AiActionPill(
                        key: const Key('ai_retry_button'),
                        icon: HugeIcons.strokeRoundedRefresh01,
                        label: 'Coba Lagi',
                        onTap: onRetry,
                        primary: true,
                        large: true,
                      ),
                    AiActionPill(
                      key: const Key('ai_open_statistics_button'),
                      label: 'Buka Statistik',
                      onTap: onOpenStatistics,
                      large: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _titleFor(String code) {
    return switch (code) {
      'GATEWAY_TIMEOUT' => 'Asisten sedang padat',
      'CLIENT_TIMEOUT' => 'Asisten sedang padat',
      'RATE_LIMITED' => 'Batas permintaan tercapai',
      'NETWORK_ERROR' => 'Koneksi terputus',
      'INVALID_RESPONSE' => 'Jawaban tidak valid',
      'UNAUTHORIZED' => 'Akses asisten ditolak',
      'CONFIG_ERROR' => 'Asisten belum aktif',
      'DEVICE_ID_ERROR' => 'Perangkat belum siap',
      'UPSTREAM_ERROR' => 'Layanan AI sedang bermasalah',
      'UPSTREAM_REJECTED' => 'Pertanyaan belum bisa diproses',
      'UPSTREAM_RATE_LIMITED' => 'Layanan AI sedang sibuk',
      'INVALID_UPSTREAM_RESPONSE' => 'Jawaban AI tidak valid',
      'SERVER_ERROR' || 'INTERNAL_ERROR' => 'Server asisten bermasalah',
      'INVALID_REQUEST' => 'Pertanyaan tidak valid',
      'PAYLOAD_TOO_LARGE' => 'Pertanyaan terlalu panjang',
      'INVALID_DEVICE_ID' => 'Perangkat tidak dikenali',
      'CLIENT_ERROR' => 'Asisten tidak bisa dihubungi',
      _ => 'Asisten belum bisa menjawab',
    };
  }
}
