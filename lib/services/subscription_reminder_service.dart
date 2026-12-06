import '../models/subscription.dart';
import '../utils/notification_ids.dart';
import 'hive_service.dart';
import 'notification_service.dart';

typedef ScheduleOneShot =
    Future<NotificationScheduleResult> Function({
      required int id,
      required String title,
      required String body,
      required DateTime dateTime,
    });

typedef CancelScheduled = Future<void> Function(int id);

/// Menyusun ulang notifikasi H-3 dan H-0 untuk seluruh langganan.
class SubscriptionReminderService {
  static const String scheduledIdsKey = 'subscription_reminder_ids';

  final HiveService hiveService;
  final ScheduleOneShot scheduleOneShot;
  final CancelScheduled cancelScheduled;
  final DateTime Function() _clock;

  SubscriptionReminderService({
    required this.hiveService,
    required this.scheduleOneShot,
    required this.cancelScheduled,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  Future<void> sync(List<Subscription> subscriptions) async {
    final previous = hiveService.getSetting<List<dynamic>>(
      scheduledIdsKey,
      const <dynamic>[],
    );
    for (final raw in previous) {
      final id = raw is int ? raw : int.tryParse(raw.toString());
      if (id == null) continue;
      try {
        await cancelScheduled(id);
      } catch (_) {
        // Jadwal lama yang sudah hilang tidak boleh menghentikan sinkronisasi.
      }
    }

    final now = _clock();
    final scheduledIds = <int>[];
    try {
      for (final sub in subscriptions) {
        if (!sub.isActive ||
            !sub.isConfirmed ||
            !sub.reminderEnabled ||
            sub.isIgnored) {
          continue;
        }

        final due = DateTime(
          sub.nextDueDate.year,
          sub.nextDueDate.month,
          sub.nextDueDate.day,
          9,
        );
        final candidates = <({DateTime date, bool onDueDate})>[
          (date: due.subtract(const Duration(days: 3)), onDueDate: false),
          (date: due, onDueDate: true),
        ];

        for (final candidate in candidates) {
          if (!candidate.date.isAfter(now)) continue;
          final id = NotificationIds.subscriptionReminderId(
            sub.key,
            onDueDate: candidate.onDueDate,
          );
          final result = await scheduleOneShot(
            id: id,
            title: 'Langganan: ${sub.title}',
            body:
                candidate.onDueDate
                    ? 'Tagihan ${sub.title} jatuh tempo hari ini.'
                    : 'Tagihan ${sub.title} jatuh tempo dalam 3 hari.',
            dateTime: candidate.date,
          );
          if (result.isSuccess) scheduledIds.add(id);
        }
      }

      await hiveService.setSetting(scheduledIdsKey, scheduledIds);
    } catch (error) {
      for (final id in scheduledIds) {
        try {
          await cancelScheduled(id);
        } catch (_) {
          // Rollback best-effort; error asli tetap dilempar.
        }
      }
      rethrow;
    }
  }
}
