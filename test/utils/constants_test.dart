import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/constants.dart';

void main() {
  group('Kategori manual transaksi', () {
    test('kategori pengeluaran manual tidak mengandung Tabungan', () {
      expect(Constants.manualExpenseCategories, isNot(contains('Tabungan')));
      expect(Constants.manualExpenseCategories, contains('Makanan'));
    });

    test('kategori pemasukan manual tidak mengandung Tabungan', () {
      expect(Constants.manualIncomeCategories, isNot(contains('Tabungan')));
      expect(Constants.manualIncomeCategories, contains('Gaji'));
    });

    test('kategori sistem tetap tersedia untuk riwayat dan filter', () {
      expect(Constants.expenseCategories, contains('Tabungan'));
      expect(Constants.categories, contains('Tabungan'));
    });
  });
}
