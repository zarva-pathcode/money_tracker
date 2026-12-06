import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/services/subscription_service.dart';

Subscription _sub({
  String key = 'netflix',
  DateTime? nextDueDate,
  int anchorDay = 10,
  int anchorMonth = 1,
  SubscriptionFrequency frequency = SubscriptionFrequency.monthly,
}) {
  return Subscription(
    key: key,
    title: 'Netflix',
    category: 'Hiburan',
    amount: 186000,
    frequency: frequency,
    nextDueDate: nextDueDate ?? DateTime(2026, 1, 10),
    anchorDay: anchorDay,
    anchorMonth: anchorMonth,
  );
}

void main() {
  group('SubscriptionService.addMonth', () {
    test('31 Jan -> 28 Feb -> 31 Mar mempertahankan anchor 31', () {
      final jan = DateTime(2026, 1, 31);
      final feb = SubscriptionService.addMonth(jan, anchorDay: 31);
      final mar = SubscriptionService.addMonth(feb, anchorDay: 31);

      expect(feb, DateTime(2026, 2, 28));
      expect(mar, DateTime(2026, 3, 31));
    });

    test('31 Jan 2028 -> 29 Feb 2028', () {
      expect(
        SubscriptionService.addMonth(DateTime(2028, 1, 31), anchorDay: 31),
        DateTime(2028, 2, 29),
      );
    });

    test('Desember bergulir ke Januari tahun berikutnya', () {
      expect(
        SubscriptionService.addMonth(DateTime(2026, 12, 10), anchorDay: 10),
        DateTime(2027, 1, 10),
      );
    });
  });

  group('SubscriptionService.addYear', () {
    test('29 Feb -> 28 Feb -> 29 Feb saat kabisat berikutnya', () {
      final next = SubscriptionService.addYear(
        DateTime(2028, 2, 29),
        anchorMonth: 2,
        anchorDay: 29,
      );
      final nextLeap = SubscriptionService.addYear(
        DateTime(2029, 2, 28),
        anchorMonth: 2,
        anchorDay: 29,
      );

      expect(next, DateTime(2029, 2, 28));
      expect(nextLeap, DateTime(2030, 2, 28));
    });
  });

  group('SubscriptionService.advanceAfterPayment', () {
    test('membayar lebih awal tetap memindahkan ke siklus berikutnya', () {
      final sub = _sub(nextDueDate: DateTime(2026, 12, 10));

      final advanced = SubscriptionService.advanceAfterPayment(
        sub,
        now: DateTime(2026, 12, 6),
      );

      expect(advanced.nextDueDate, DateTime(2027, 1, 10));
    });

    test('melewati beberapa siklus yang sudah lewat', () {
      final sub = _sub(nextDueDate: DateTime(2026, 1, 10));

      final advanced = SubscriptionService.advanceAfterPayment(
        sub,
        now: DateTime(2026, 4, 5),
      );

      expect(advanced.nextDueDate, DateTime(2026, 4, 10));
    });

    test('langganan tahunan maju satu tahun', () {
      final sub = _sub(
        nextDueDate: DateTime(2026, 3, 1),
        anchorDay: 1,
        anchorMonth: 3,
        frequency: SubscriptionFrequency.yearly,
      );

      final advanced = SubscriptionService.advanceAfterPayment(
        sub,
        now: DateTime(2026, 12, 6),
      );

      expect(advanced.nextDueDate, DateTime(2027, 3, 1));
    });
  });

  group('Subscription.fromMap', () {
    test('membaca record lama tanpa field baru', () {
      final sub = Subscription.fromMap({
        'key': 'spotify',
        'title': 'Spotify',
        'category': 'Hiburan',
        'amount': 86900,
        'dayOfMonth': 20,
        'isAutoDetected': true,
        'isActive': true,
      }, now: DateTime(2026, 12, 6));

      expect(sub.frequency, SubscriptionFrequency.monthly);
      expect(sub.source, SubscriptionSource.detected);
      expect(sub.isConfirmed, isFalse);
      expect(sub.reminderEnabled, isFalse);
      expect(sub.anchorDay, 20);
      expect(sub.nextDueDate, DateTime(2026, 12, 20));
    });

    test('record manual lama tetap terkonfirmasi', () {
      final sub = Subscription.fromMap({
        'key': 'manual',
        'title': 'Manual',
        'category': 'Lainnya',
        'amount': 50000,
        'dayOfMonth': 2,
        'isAutoDetected': false,
      }, now: DateTime(2026, 12, 6));

      expect(sub.source, SubscriptionSource.manual);
      expect(sub.isConfirmed, isTrue);
      expect(sub.nextDueDate, DateTime(2027, 1, 2));
    });

    test('toMap lalu fromMap mempertahankan data', () {
      final original = _sub(
        nextDueDate: DateTime(2026, 3, 31),
        anchorDay: 31,
        anchorMonth: 3,
      );

      final restored = Subscription.fromMap(original.toMap());

      expect(restored.key, original.key);
      expect(restored.nextDueDate, original.nextDueDate);
      expect(restored.anchorDay, 31);
      expect(restored.frequency, SubscriptionFrequency.monthly);
      expect(restored.isConfirmed, isTrue);
    });
  });
}
