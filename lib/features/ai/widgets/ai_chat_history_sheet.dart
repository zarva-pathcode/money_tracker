import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/models/ai_chat_session.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

/// Kelompok riwayat sesi chat berdasarkan rentang waktu.
class AiChatHistoryGroup {
  const AiChatHistoryGroup({required this.label, required this.sessions});

  final String label;
  final List<AiChatSession> sessions;
}

/// Mengelompokkan sesi terurut terbaru menjadi: Hari ini, Minggu ini, Lebih lama.
List<AiChatHistoryGroup> groupAiChatSessions(
  List<AiChatSession> sessions,
  DateTime now,
) {
  final startOfToday = DateTime(now.year, now.month, now.day);
  final startOfWeek = startOfToday.subtract(const Duration(days: 6));

  final today = <AiChatSession>[];
  final thisWeek = <AiChatSession>[];
  final older = <AiChatSession>[];

  for (final session in sessions) {
    final ts = session.updatedAt;
    if (!ts.isBefore(startOfToday)) {
      today.add(session);
    } else if (!ts.isBefore(startOfWeek)) {
      thisWeek.add(session);
    } else {
      older.add(session);
    }
  }

  return <AiChatHistoryGroup>[
    if (today.isNotEmpty) AiChatHistoryGroup(label: 'Hari ini', sessions: today),
    if (thisWeek.isNotEmpty)
      AiChatHistoryGroup(label: 'Minggu ini', sessions: thisWeek),
    if (older.isNotEmpty)
      AiChatHistoryGroup(label: 'Lebih lama', sessions: older),
  ];
}

/// Membuka bottom sheet kaca berisi daftar riwayat percakapan Asisten AI.
Future<void> showAiChatHistorySheet(
  BuildContext context, {
  DateTime Function()? now,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppTheme.sheetSurface,
    barrierColor: AppTheme.sheetBarrier,
    shape: AppTheme.sheetShape,
    clipBehavior: Clip.antiAlias,
    builder: (sheetContext) => _AiChatHistorySheet(now: now ?? DateTime.now),
  );
}

class _AiChatHistorySheet extends StatelessWidget {
  const _AiChatHistorySheet({required this.now});

  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AiChatProvider>();
    final sessions = provider.sessions;
    final activeId = provider.activeSessionId;
    final groups = groupAiChatSessions(sessions, now());

    return AppGlassSheet(
      maxHeightFraction: 0.80,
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
                    'Riwayat Percakapan',
                    key: Key('ai_history_sheet_title'),
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${sessions.length} percakapan tersimpan lokal',
                    style: const TextStyle(
                      color: AppTheme.slateText,
                      fontSize: 12,
                      fontFeatures: AppTheme.tabularFigures,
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
            const SizedBox(height: 14),
            if (sessions.isEmpty)
              const _EmptyHistoryState()
            else
              for (var g = 0; g < groups.length; g++) ...[
                if (g > 0) const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    groups[g].label,
                    style: const TextStyle(
                      color: AppTheme.slateText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                for (var i = 0; i < groups[g].sessions.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _HistorySessionTile(
                    session: groups[g].sessions[i],
                    isActive: groups[g].sessions[i].id == activeId,
                    onTap: () {
                      provider.openSession(groups[g].sessions[i].id);
                      Navigator.of(context).pop();
                    },
                    onDelete:
                        () => provider.deleteSession(groups[g].sessions[i].id),
                  ),
                ],
              ],
          ],
        ),
      ),
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('ai_history_empty_state'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.white.withValues(alpha: 0.85)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.deepInk.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedBubbleChat,
                color: AppTheme.deepInk,
                size: 20,
                strokeWidth: 1.7,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada riwayat percakapan',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Percakapanmu disimpan otomatis di perangkat agar bisa dibuka lagi kapan saja.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistorySessionTile extends StatelessWidget {
  const _HistorySessionTile({
    required this.session,
    required this.isActive,
    required this.onTap,
    required this.onDelete,
  });

  final AiChatSession session;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String _formatDateTime(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mon = _months[dt.month - 1];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$dd $mon, $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('ai_history_item_${session.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            color:
                isActive
                    ? AppTheme.white.withValues(alpha: 0.94)
                    : AppTheme.white.withValues(alpha: 0.56),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color:
                  isActive
                      ? AppTheme.deepInk.withValues(alpha: 0.35)
                      : AppTheme.white.withValues(alpha: 0.85),
              width: isActive ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 13.5,
                        height: 18 / 13.5,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _formatDateTime(session.updatedAt),
                          style: const TextStyle(
                            color: AppTheme.slateText,
                            fontSize: 11.5,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                        if (isActive)
                          Container(
                            key: Key('ai_history_active_badge_${session.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.deepInk,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Aktif',
                              style: TextStyle(
                                color: AppTheme.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: Key('ai_history_delete_${session.id}'),
                onPressed: onDelete,
                tooltip: 'Hapus percakapan',
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedDelete02,
                  color: AppTheme.slateText,
                  size: 18,
                  strokeWidth: 1.7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
