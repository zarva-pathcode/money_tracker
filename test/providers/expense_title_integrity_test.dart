import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/expense_provider.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  late FakeHiveService hive;
  late ExpenseProvider provider;

  setUp(() {
    hive = FakeHiveService();
    provider = ExpenseProvider(hiveService: hive, syncRecentWidget: false);
  });

  Expense tx(String id, String title, {double amount = 20000}) {
    return Expense(
      id: id,
      title: title,
      amount: amount,
      date: DateTime(2026, 12, 5),
      category: 'Makanan',
      type: 'expense',
    );
  }

  List<String> savedTitles() =>
      hive.getAllExpenses().map((expense) => expense.title).toList()..sort();

  group('Integritas judul transaksi', () {
    test('skenario user: Beli Kopi lalu Kopi Sachet tetap berbeda', () async {
      await provider.addExpense(tx('e1', 'Beli Kopi'));
      await provider.addExpense(tx('e2', 'Kopi Sachet'));

      expect(savedTitles(), ['Beli Kopi', 'Kopi Sachet']);
    });

    test(
      'judul baru tidak ditimpa judul lama yang memuat semua katanya',
      () async {
        await provider.addExpense(tx('e1', 'Beli Kopi Sachet'));
        await provider.addExpense(tx('e2', 'Kopi Sachet'));

        expect(savedTitles(), ['Beli Kopi Sachet', 'Kopi Sachet']);
      },
    );

    test(
      'judul pendek tidak dinaikkan menjadi judul lama yang lebih panjang',
      () async {
        await provider.addExpense(tx('e1', 'Beli Kopi'));
        await provider.addExpense(tx('e2', 'Kopi'));

        expect(savedTitles(), ['Beli Kopi', 'Kopi']);
      },
    );

    test('judul dengan kemiripan tinggi tetap disimpan apa adanya', () async {
      await provider.addExpense(tx('e1', 'Gojek Indonesia'));
      await provider.addExpense(tx('e2', 'Gojek'));

      expect(savedTitles(), ['Gojek', 'Gojek Indonesia']);
    });

    test('edit judul tidak boleh dibelokkan ke judul transaksi lain', () async {
      await provider.addExpense(tx('e1', 'Beli Kopi'));
      final original = hive.getAllExpenses().single;

      await provider.editExpense(original.copyWith(title: 'Kopi Sachet'));

      expect(hive.getAllExpenses().single.title, 'Kopi Sachet');
    });

    test('batch add mempertahankan setiap judul secara individual', () async {
      await provider.addAllExpenses([
        tx('e1', 'Beli Kopi'),
        tx('e2', 'Kopi Sachet'),
        tx('e3', 'Kopi'),
      ]);

      expect(savedTitles(), ['Beli Kopi', 'Kopi', 'Kopi Sachet']);
    });

    test(
      'gagal tulis Hive tidak mengubah judul lama dan tidak partial write',
      () async {
        await provider.addExpense(tx('e1', 'Beli Kopi'));
        hive.failAfterWrites = hive.writeAttempts;

        await expectLater(
          () => provider.addExpense(tx('e2', 'Kopi Sachet')),
          throwsA(isA<HiveError>()),
        );

        expect(hive.getAllExpenses().length, 1);
        expect(hive.getAllExpenses().single.title, 'Beli Kopi');
      },
    );
  });
}
