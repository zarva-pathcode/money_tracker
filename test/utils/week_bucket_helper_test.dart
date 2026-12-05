import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/utils/week_bucket_helper.dart';

Expense _tx(
  String id,
  double amount,
  DateTime date, {
  String type = 'expense',
}) {
  return Expense(
    id: id,
    title: id,
    amount: amount,
    date: date,
    category: type == 'income' ? 'Gaji' : 'Makanan',
    type: type,
  );
}

void main() {
  group('WeekBucketHelper bucketIndex', () {
    final start = DateTime(2026, 1, 1);

    test('batas hari 1,7,8,14,15,21,22,28,29,30,31 konsisten 5 bucket', () {
      final expected = <int, int>{
        1: 0,
        7: 0,
        8: 1,
        14: 1,
        15: 2,
        21: 2,
        22: 3,
        28: 3,
        29: 4,
        30: 4,
        31: 4,
      };
      expected.forEach((day, bucket) {
        expect(
          WeekBucketHelper.bucketIndex(DateTime(2026, 1, day), start),
          bucket,
          reason: 'tanggal $day',
        );
      });
    });

    test('periode gajian payDay 25 memakai offset dari 25 Des', () {
      final periodStart = DateTime(2025, 12, 25);
      expect(
        WeekBucketHelper.bucketIndex(DateTime(2025, 12, 31), periodStart),
        0,
      );
      expect(
        WeekBucketHelper.bucketIndex(DateTime(2026, 1, 1), periodStart),
        1,
      );
      expect(
        WeekBucketHelper.bucketIndex(DateTime(2026, 1, 22), periodStart),
        4,
      );
      expect(
        WeekBucketHelper.bucketIndex(DateTime(2026, 1, 24), periodStart),
        4,
      );
    });
  });

  group('WeekBucketHelper.summarize', () {
    test('menghitung income/expense non-Tabungan per bucket dan selalu 5', () {
      final start = DateTime(2026, 1, 1);
      final summary = WeekBucketHelper.summarize([
        _tx('a', 100000, DateTime(2026, 1, 1)),
        _tx('b', 200000, DateTime(2026, 1, 8)),
        _tx('c', 300000, DateTime(2026, 1, 30)),
        _tx('d', 500000, DateTime(2026, 1, 9), type: 'income'),
        Expense(
          id: 'saving',
          title: 'Setor',
          amount: 900000,
          date: DateTime(2026, 1, 10),
          category: 'Tabungan',
          type: 'expense',
        ),
      ], periodStart: start);

      expect(summary.length, 5);
      expect(summary[0].expense, 100000);
      expect(summary[0].income, 0);
      expect(summary[1].expense, 200000);
      expect(summary[1].income, 500000);
      expect(summary[3].expense, 0);
      expect(summary[4].expense, 300000);
      expect(
        summary
            .expand((b) => <double>[b.expense, b.income])
            .fold<double>(0, (a, b) => a + b),
        1100000,
      );
    });
  });
}
