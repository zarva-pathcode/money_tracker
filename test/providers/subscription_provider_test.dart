import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import '../helpers/fake_hive_service.dart';

Subscription _sub({
  String key = 'netflix',
  String title = 'Netflix',
  double amount = 186000,
  DateTime? nextDueDate,
  bool isActive = true,
  bool reminderEnabled = true,
  bool isConfirmed = true,
  bool isIgnored = false,
  SubscriptionSource source = SubscriptionSource.manual,
}) {
  return Subscription(
    key: key,
    title: title,
    category: 'Hiburan',
    amount: amount,
    frequency: SubscriptionFrequency.monthly,
    nextDueDate: nextDueDate ?? DateTime(2026, 12, 10),
    anchorDay: 10,
    anchorMonth: 12,
    isActive: isActive,
    reminderEnabled: reminderEnabled,
    isConfirmed: isConfirmed,
    isIgnored: isIgnored,
    source: source,
  );
}

SubscriptionProvider _provider(
  FakeHiveService hive, {
  DateTime Function()? clock,
  void Function()? onSync,
}) {
  return SubscriptionProvider(
    hiveService: hive,
    reminderService: SubscriptionReminderService(
      hiveService: hive,
      scheduleOneShot: ({
        required int id,
        required String title,
        required String body,
        required DateTime dateTime,
      }) async {
        onSync?.call();
        return NotificationScheduleResult.success;
      },
      cancelScheduled: (_) async {},
      clock: clock ?? () => DateTime(2026, 12, 6),
    ),
    clock: clock ?? () => DateTime(2026, 12, 6),
  );
}

void main() {
  test('add menyimpan langganan ke Hive', () async {
    final hive = FakeHiveService();
    final provider = _provider(hive);
    await provider.load();

    await provider.add(_sub());

    expect(provider.subscriptions, hasLength(1));
    expect(hive.getAllSubscriptions()['netflix']?['title'], 'Netflix');
    expect(provider.hasActiveReminders, isTrue);
  });

  test('gagal simpan mengembalikan daftar ke kondisi sebelumnya', () async {
    final hive = FakeHiveService();
    final provider = _provider(hive);
    await provider.load();

    hive.failAfterWrites = 0;

    await expectLater(provider.add(_sub()), throwsA(isA<HiveError>()));

    expect(provider.subscriptions, isEmpty);
    expect(hive.getAllSubscriptions(), isEmpty);
  });

  test('markPaid memajukan tanggal dan menyimpan lastPaidAt', () async {
    final hive = FakeHiveService();
    final provider = _provider(hive);
    await provider.load();
    await provider.add(_sub());

    await provider.markPaid('netflix');

    final saved = provider.subscriptions.single;
    expect(saved.nextDueDate, DateTime(2027, 1, 10));
    expect(saved.lastPaidAt, DateTime(2026, 12, 6));
  });

  test(
    'refreshCandidates dan ignoreCandidate menyembunyikan kandidat',
    () async {
      final hive = FakeHiveService();
      final provider = _provider(hive);
      await provider.load();
      final expenses = [
        Expense(
          id: '1',
          title: 'Spotify',
          amount: 86900,
          date: DateTime(2026, 1, 20),
          category: 'Hiburan',
        ),
        Expense(
          id: '2',
          title: 'Spotify',
          amount: 86900,
          date: DateTime(2026, 2, 20),
          category: 'Hiburan',
        ),
        Expense(
          id: '3',
          title: 'Spotify',
          amount: 86900,
          date: DateTime(2026, 3, 20),
          category: 'Hiburan',
        ),
      ];

      await provider.refreshCandidates(expenses);
      expect(provider.candidates, hasLength(1));

      await provider.ignoreCandidate('spotify');
      await provider.refreshCandidates(expenses);

      expect(provider.candidates, isEmpty);
      expect(provider.subscriptions.single.isIgnored, isTrue);
    },
  );

  test('delete menghapus dari state dan Hive', () async {
    final hive = FakeHiveService();
    final provider = _provider(hive);
    await provider.load();
    await provider.add(_sub());

    await provider.delete('netflix');

    expect(provider.subscriptions, isEmpty);
    expect(hive.getAllSubscriptions(), isEmpty);
  });

  test('setActive false mengeluarkan dari daftar aktif', () async {
    final hive = FakeHiveService();
    final provider = _provider(hive);
    await provider.load();
    await provider.add(_sub());

    await provider.setActive('netflix', false);

    expect(provider.activeSubscriptions, isEmpty);
    expect(provider.subscriptions.single.isActive, isFalse);
  });

  test(
    'load memigrasikan data auto-detected lama menjadi belum terkonfirmasi',
    () async {
      final hive = FakeHiveService();
      await hive.saveSubscription('legacy', {
        'key': 'legacy',
        'title': 'Legacy',
        'category': 'Lainnya',
        'amount': 50000,
        'dayOfMonth': 5,
        'isAutoDetected': true,
        'isActive': true,
      });
      final provider = _provider(hive);

      await provider.load();

      final saved = provider.subscriptions.single;
      expect(saved.isConfirmed, isFalse);
      expect(saved.reminderEnabled, isFalse);
      expect(provider.activeSubscriptions, isEmpty);
    },
  );

  test(
    'menambah kandidat terkonfirmasi mempertahankan sumber detected',
    () async {
      final hive = FakeHiveService();
      final provider = _provider(hive);
      await provider.load();
      final candidate = SubscriptionCandidate(
        key: 'spotify',
        title: 'Spotify',
        category: 'Hiburan',
        amount: 86900,
        suggestedDueDate: DateTime(2026, 4, 20),
        anchorDay: 20,
        occurrences: 3,
        lastSeen: DateTime(2026, 3, 20),
      );

      await provider.add(candidate.toSubscription());

      expect(provider.subscriptions.single.source, SubscriptionSource.detected);
      expect(provider.subscriptions.single.isConfirmed, isTrue);
      expect(provider.subscriptions.single.reminderEnabled, isTrue);
    },
  );

  test('mutasi memanggil sinkronisasi pengingat', () async {
    var syncCalls = 0;
    final hive = FakeHiveService();
    final provider = _provider(hive, onSync: () => syncCalls++);
    await provider.load();
    final before = syncCalls;

    await provider.add(_sub());

    expect(syncCalls, greaterThan(before));
  });
}
