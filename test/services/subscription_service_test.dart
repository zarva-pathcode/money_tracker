import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/services/subscription_service.dart';

void main() {
  group('SubscriptionService.detectSubscriptions', () {
    test('kurang dari 5 expenses — return []', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'A',
          amount: 10000,
          date: DateTime(2026, 1, 5),
          category: 'Makanan',
        ),
      ];
      expect(SubscriptionService.detectSubscriptions(expenses), isEmpty);
    });

    test('3 transaksi judul sama + tanggal mirip — detected', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Spotify',
          amount: 15000,
          date: DateTime(2026, 1, 5),
          category: 'Hiburan',
        ),
        Expense(
          id: '2',
          title: 'Spotify',
          amount: 15000,
          date: DateTime(2026, 2, 5),
          category: 'Hiburan',
        ),
        Expense(
          id: '3',
          title: 'Spotify',
          amount: 15000,
          date: DateTime(2026, 3, 7),
          category: 'Hiburan',
        ),
        Expense(
          id: '4',
          title: 'Makan Siang',
          amount: 25000,
          date: DateTime(2026, 1, 8),
          category: 'Makanan',
        ),
        Expense(
          id: '5',
          title: 'Makan Siang',
          amount: 25000,
          date: DateTime(2026, 2, 8),
          category: 'Makanan',
        ),
      ];
      final result = SubscriptionService.detectSubscriptions(expenses);
      expect(result.length, 1);
      expect(result.first.title, 'Spotify');
      expect(result.first.dayOfMonth, 5);
    });

    test('transaksi dengan judul mirip — grouped by similarity', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Netflix',
          amount: 45000,
          date: DateTime(2026, 1, 10),
          category: 'Hiburan',
        ),
        Expense(
          id: '2',
          title: 'netflix',
          amount: 45000,
          date: DateTime(2026, 2, 11),
          category: 'Hiburan',
        ),
        Expense(
          id: '3',
          title: 'Netflix',
          amount: 45000,
          date: DateTime(2026, 3, 10),
          category: 'Hiburan',
        ),
        Expense(
          id: '4',
          title: 'Beli Bensin',
          amount: 50000,
          date: DateTime(2026, 1, 15),
          category: 'Transportasi',
        ),
        Expense(
          id: '5',
          title: 'Bensin',
          amount: 55000,
          date: DateTime(2026, 2, 15),
          category: 'Transportasi',
        ),
      ];
      final result = SubscriptionService.detectSubscriptions(expenses);
      expect(result.length, 1);
    });

    test('transaksi < 3 kali — tidak terdeteksi', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Harian',
          amount: 5000,
          date: DateTime(2026, 1, 5),
          category: 'Makanan',
        ),
        Expense(
          id: '2',
          title: 'Harian',
          amount: 5000,
          date: DateTime(2026, 2, 5),
          category: 'Makanan',
        ),
      ];
      final result = SubscriptionService.detectSubscriptions(expenses);
      expect(result, isEmpty);
    });

    test('tanggal tidak konsisten (beda > 2 hari) — tidak terdeteksi', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'AXIS',
          amount: 50000,
          date: DateTime(2026, 1, 5),
          category: 'Telepon',
        ),
        Expense(
          id: '2',
          title: 'AXIS',
          amount: 50000,
          date: DateTime(2026, 2, 5),
          category: 'Telepon',
        ),
        Expense(
          id: '3',
          title: 'AXIS',
          amount: 50000,
          date: DateTime(2026, 3, 15),
          category: 'Telepon',
        ),
        Expense(
          id: '4',
          title: 'Makan Siang',
          amount: 25000,
          date: DateTime(2026, 1, 8),
          category: 'Makanan',
        ),
        Expense(
          id: '5',
          title: 'Makan Siang',
          amount: 25000,
          date: DateTime(2026, 2, 8),
          category: 'Makanan',
        ),
      ];
      final result = SubscriptionService.detectSubscriptions(expenses);
      expect(result, isEmpty);
    });

    test('kategori Tabungan di-skip', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Tabungan',
          amount: 100000,
          date: DateTime(2026, 1, 5),
          category: 'Tabungan',
        ),
        Expense(
          id: '2',
          title: 'Tabungan',
          amount: 100000,
          date: DateTime(2026, 2, 5),
          category: 'Tabungan',
        ),
        Expense(
          id: '3',
          title: 'Tabungan',
          amount: 100000,
          date: DateTime(2026, 3, 5),
          category: 'Tabungan',
        ),
        Expense(
          id: '4',
          title: 'Makan Siang',
          amount: 25000,
          date: DateTime(2026, 1, 8),
          category: 'Makanan',
        ),
        Expense(
          id: '5',
          title: 'Makan Siang',
          amount: 25000,
          date: DateTime(2026, 2, 8),
          category: 'Makanan',
        ),
      ];
      final result = SubscriptionService.detectSubscriptions(expenses);
      expect(result, isEmpty);
    });
  });

  group('SubscriptionInfo.fromMap / toMap', () {
    test('toMap lalu fromMap — data sama', () {
      final original = SubscriptionInfo(
        key: 'netflix',
        title: 'Netflix',
        category: 'Hiburan',
        amount: 45000,
        dayOfMonth: 10,
        isAutoDetected: true,
        isActive: true,
      );
      final map = original.toMap();
      final restored = SubscriptionInfo.fromMap(map);
      expect(restored.key, original.key);
      expect(restored.title, original.title);
      expect(restored.amount, original.amount);
      expect(restored.dayOfMonth, original.dayOfMonth);
      expect(restored.isAutoDetected, true);
    });

    test('fromMap dengan nilai default', () {
      final map = <String, dynamic>{
        'key': 'test',
        'title': 'Test',
        'category': 'Lainnya',
        'amount': 10000,
        'dayOfMonth': 1,
      };
      final sub = SubscriptionInfo.fromMap(map);
      expect(sub.isAutoDetected, false);
      expect(sub.isActive, true);
    });
  });

  group('SubscriptionService.isKnownSubscription', () {
    test('title cocok — return true', () {
      final subs = [
        SubscriptionInfo(
          key: 's',
          title: 'Spotify',
          category: 'Hiburan',
          amount: 15000,
          dayOfMonth: 5,
        ),
      ];
      expect(SubscriptionService.isKnownSubscription('Spotify', subs), true);
    });

    test('title sedikit berbeda — return true (fuzzy)', () {
      final subs = [
        SubscriptionInfo(
          key: 's',
          title: 'Langganan Spotify',
          category: 'Hiburan',
          amount: 15000,
          dayOfMonth: 5,
        ),
      ];
      expect(SubscriptionService.isKnownSubscription('Spotify', subs), true);
    });

    test('title beda total — return false', () {
      final subs = [
        SubscriptionInfo(
          key: 'g',
          title: 'Grab',
          category: 'Transportasi',
          amount: 10000,
          dayOfMonth: 15,
        ),
      ];
      expect(SubscriptionService.isKnownSubscription('Netflix', subs), false);
    });

    test('list kosong — return false', () {
      expect(SubscriptionService.isKnownSubscription('Any', []), false);
    });
  });

  group('SubscriptionService.detectSubscriptions (chaos beban tinggi)', () {
    test(
      '3.000 transaksi selesai cepat dan tetap akurat mendeteksi langganan',
      () {
        final expenses = <Expense>[
          // 2 langganan rutin (Netflix & Spotify)
          for (int m = 1; m <= 3; m++)
            Expense(
              id: 'nf-$m',
              title: 'Netflix Premium',
              amount: 186000,
              date: DateTime(2026, m, 10),
              category: 'Hiburan',
            ),
          for (int m = 1; m <= 3; m++)
            Expense(
              id: 'sp-$m',
              title: 'Spotify Family',
              amount: 86900,
              date: DateTime(2026, m, 20),
              category: 'Hiburan',
            ),
        ];

        // 2.994 transaksi acak dengan judul bervariasi
        for (int i = 0; i < 2994; i++) {
          expenses.add(
            Expense(
              id: 'rnd-$i',
              title: 'Transaksi Harian Ke $i',
              amount: 15000 + (i % 50) * 1000,
              date: DateTime(2026, (i % 12) + 1, (i % 28) + 1),
              category: 'Makanan',
            ),
          );
        }

        final sw = Stopwatch()..start();
        final result = SubscriptionService.detectSubscriptions(expenses);
        sw.stop();

        expect(result.length, 2);
        expect(result.map((s) => s.title).toSet(), {
          'Netflix Premium',
          'Spotify Family',
        });
        expect(sw.elapsedMilliseconds, lessThan(1500));
      },
    );
  });

  group('SubscriptionService.detectCandidates', () {
    test('3 transaksi di bulan berbeda menjadi kandidat', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Netflix',
          amount: 186000,
          date: DateTime(2026, 1, 10),
          category: 'Hiburan',
        ),
        Expense(
          id: '2',
          title: 'Netflix',
          amount: 186000,
          date: DateTime(2026, 2, 10),
          category: 'Hiburan',
        ),
        Expense(
          id: '3',
          title: 'Netflix',
          amount: 186000,
          date: DateTime(2026, 3, 10),
          category: 'Hiburan',
        ),
      ];

      final result = SubscriptionService.detectCandidates(expenses, const []);

      expect(result, hasLength(1));
      expect(result.single.title, 'Netflix');
      expect(result.single.occurrences, 3);
      expect(result.single.suggestedDueDate, DateTime(2026, 4, 10));
    });

    test('tiga transaksi dalam bulan yang sama bukan kandidat', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Kopi',
          amount: 25000,
          date: DateTime(2026, 1, 5),
          category: 'Makanan',
        ),
        Expense(
          id: '2',
          title: 'Kopi',
          amount: 25000,
          date: DateTime(2026, 1, 6),
          category: 'Makanan',
        ),
        Expense(
          id: '3',
          title: 'Kopi',
          amount: 25000,
          date: DateTime(2026, 1, 7),
          category: 'Makanan',
        ),
      ];

      expect(SubscriptionService.detectCandidates(expenses, const []), isEmpty);
    });

    test('akhir bulan tetap terdeteksi', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Hosting',
          amount: 150000,
          date: DateTime(2026, 1, 31),
          category: 'Lainnya',
        ),
        Expense(
          id: '2',
          title: 'Hosting',
          amount: 150000,
          date: DateTime(2026, 2, 28),
          category: 'Lainnya',
        ),
        Expense(
          id: '3',
          title: 'Hosting',
          amount: 150000,
          date: DateTime(2026, 3, 31),
          category: 'Lainnya',
        ),
      ];

      final result = SubscriptionService.detectCandidates(expenses, const []);

      expect(result, hasLength(1));
      expect(result.single.anchorDay, 31);
    });

    test('nominal di luar 35% median ditolak', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Makan Siang',
          amount: 15000,
          date: DateTime(2026, 1, 5),
          category: 'Makanan',
        ),
        Expense(
          id: '2',
          title: 'Makan Siang',
          amount: 50000,
          date: DateTime(2026, 2, 5),
          category: 'Makanan',
        ),
        Expense(
          id: '3',
          title: 'Makan Siang',
          amount: 200000,
          date: DateTime(2026, 3, 5),
          category: 'Makanan',
        ),
      ];

      expect(SubscriptionService.detectCandidates(expenses, const []), isEmpty);
    });

    test('langganan terkonfirmasi tidak menjadi kandidat', () {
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
      final existing = [
        Subscription(
          key: 'spotify',
          title: 'Spotify',
          category: 'Hiburan',
          amount: 86900,
          frequency: SubscriptionFrequency.monthly,
          nextDueDate: DateTime(2026, 4, 20),
          anchorDay: 20,
          anchorMonth: 1,
        ),
      ];

      expect(SubscriptionService.detectCandidates(expenses, existing), isEmpty);
    });

    test('kandidat yang diabaikan tidak muncul lagi', () {
      final expenses = [
        Expense(
          id: '1',
          title: 'Netflix',
          amount: 186000,
          date: DateTime(2026, 1, 10),
          category: 'Hiburan',
        ),
        Expense(
          id: '2',
          title: 'Netflix',
          amount: 186000,
          date: DateTime(2026, 2, 10),
          category: 'Hiburan',
        ),
        Expense(
          id: '3',
          title: 'Netflix',
          amount: 186000,
          date: DateTime(2026, 3, 10),
          category: 'Hiburan',
        ),
      ];
      final existing = [
        Subscription(
          key: 'netflix',
          title: 'Netflix',
          category: 'Hiburan',
          amount: 186000,
          frequency: SubscriptionFrequency.monthly,
          nextDueDate: DateTime(2026, 4, 10),
          anchorDay: 10,
          anchorMonth: 1,
          isIgnored: true,
          isConfirmed: false,
        ),
      ];

      expect(SubscriptionService.detectCandidates(expenses, existing), isEmpty);
    });
  });
}
