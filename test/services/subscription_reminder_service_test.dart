import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import '../helpers/fake_hive_service.dart';

Subscription _subscription({
  String key = 'netflix',
  DateTime? nextDueDate,
  bool isActive = true,
  bool reminderEnabled = true,
  int anchorDay = 10,
}) {
  return Subscription(
    key: key,
    title: 'Netflix',
    category: 'Hiburan',
    amount: 186000,
    frequency: SubscriptionFrequency.monthly,
    nextDueDate: nextDueDate ?? DateTime(2026, 12, 10),
    anchorDay: anchorDay,
    anchorMonth: 12,
    isActive: isActive,
    reminderEnabled: reminderEnabled,
  );
}

void main() {
  test('menjadwalkan H-3 dan H-0 untuk langganan aktif', () async {
    final scheduled = <({int id, DateTime date})>[];
    final service = SubscriptionReminderService(
      hiveService: FakeHiveService(),
      scheduleOneShot: ({
        required int id,
        required String title,
        required String body,
        required DateTime dateTime,
      }) async {
        scheduled.add((id: id, date: dateTime));
        return NotificationScheduleResult.success;
      },
      cancelScheduled: (_) async {},
      clock: () => DateTime(2026, 12, 6, 10),
    );

    await service.sync([_subscription()]);

    expect(scheduled, hasLength(2));
    expect(scheduled.map((item) => item.date).toSet(), {
      DateTime(2026, 12, 7, 9),
      DateTime(2026, 12, 10, 9),
    });
  });

  test('ID lama dibatalkan sebelum jadwal baru disusun', () async {
    final hive = FakeHiveService();
    await hive.setSetting('subscription_reminder_ids', [3001, 3002]);
    final cancelled = <int>[];
    final service = SubscriptionReminderService(
      hiveService: hive,
      scheduleOneShot:
          ({
            required int id,
            required String title,
            required String body,
            required DateTime dateTime,
          }) async => NotificationScheduleResult.success,
      cancelScheduled: (id) async => cancelled.add(id),
      clock: () => DateTime(2026, 12, 6, 10),
    );

    await service.sync([_subscription()]);

    expect(cancelled, containsAll([3001, 3002]));
  });

  test('langganan pause atau pengingat mati tidak dijadwalkan', () async {
    final scheduled = <int>[];
    final service = SubscriptionReminderService(
      hiveService: FakeHiveService(),
      scheduleOneShot: ({
        required int id,
        required String title,
        required String body,
        required DateTime dateTime,
      }) async {
        scheduled.add(id);
        return NotificationScheduleResult.success;
      },
      cancelScheduled: (_) async {},
      clock: () => DateTime(2026, 12, 6, 10),
    );

    await service.sync([
      _subscription(key: 'paused', isActive: false),
      _subscription(key: 'no-reminder', reminderEnabled: false),
    ]);

    expect(scheduled, isEmpty);
  });

  test('gagal menjadwalkan tidak menyimpan ID dan tidak melempar', () async {
    final hive = FakeHiveService();
    final service = SubscriptionReminderService(
      hiveService: hive,
      scheduleOneShot:
          ({
            required int id,
            required String title,
            required String body,
            required DateTime dateTime,
          }) async => NotificationScheduleResult.error,
      cancelScheduled: (_) async {},
      clock: () => DateTime(2026, 12, 6, 10),
    );

    await service.sync([_subscription()]);

    expect(hive.getSetting('subscription_reminder_ids', <int>[]), isEmpty);
  });
}
