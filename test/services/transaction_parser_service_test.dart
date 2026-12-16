import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/transaction_parser_service.dart';
import 'package:money_tracker/services/dictionary_service.dart';
import 'package:money_tracker/utils/constants.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await DictionaryService.instance.init();
  });

  group('TransactionParserService.parse', () {
    test('input kosong — return []', () {
      expect(TransactionParserService.parse(''), isEmpty);
      expect(TransactionParserService.parse('   '), isEmpty);
    });

    test('expense sederhana: "beli nasi 15000"', () {
      final result = TransactionParserService.parse('beli nasi 15000');
      expect(result.length, 1);
      expect(result.first.type, 'expense');
      expect(result.first.amount, 15000);
    });

    test('income: "gajian 5000000"', () {
      final result = TransactionParserService.parse('gajian 5000000');
      expect(result.length, 1);
      expect(result.first.type, 'income');
      expect(result.first.amount, 5000000);
    });

    test('multi transaksi: "beli nasi 15000 dan kopi 5000"', () {
      final result = TransactionParserService.parse(
        'beli nasi 15000 dan kopi 5000',
      );
      expect(result.length, 1);
      expect(result.first.amount, 20000);
    });

    test('angka dengan suffix rb', () {
      final result = TransactionParserService.parse('beli baju 50rb');
      expect(result.length, 1);
      expect(result.first.amount, 50000);
    });

    test('angka dengan suffix ribu', () {
      final result = TransactionParserService.parse('beli sembako 100 ribu');
      expect(result.length, 1);
      expect(result.first.amount, 100000);
    });

    test('teks tanpa angka — return []', () {
      final result = TransactionParserService.parse('beli nasi goreng');
      expect(result, isEmpty);
    });

    test('trailing dot pada nominal tetap terbaca', () {
      final result = TransactionParserService.parse('kopi 25.000.');

      expect(result.length, 1);
      expect(result.first.amount, 25000);
      expect(result.first.description.toLowerCase(), contains('kopi'));
    });

    test('dua transaksi dengan koma dan titik penutup', () {
      final result = TransactionParserService.parse(
        'parkir 2.000, makan 15.000.',
      );

      expect(result.length, 2);
      expect(result.map((e) => e.amount).toSet(), {2000, 15000});
    });

    test('titik ribuan di tengah nominal tidak ikut terhapus', () {
      final result = TransactionParserService.parse('belanja 1.250.000!');

      expect(result.length, 1);
      expect(result.first.amount, 1250000);
    });

    test('kalimat voice pengeluaran lengkap dipetakan ke Makanan', () {
      final result = TransactionParserService.parse('beli makan siang 25 ribu');

      expect(result.length, 1);
      expect(result.first.type, 'expense');
      expect(result.first.amount, 25000);
      expect(result.first.category, 'Makanan');
      expect(result.first.description, isNotEmpty);
    });

    test('kalimat voice pemasukan gaji dipetakan ke Gaji', () {
      final result = TransactionParserService.parse('gaji 5 juta');

      expect(result.length, 1);
      expect(result.first.type, 'income');
      expect(result.first.amount, 5000000);
      expect(result.first.category, 'Gaji');
    });

    test('prefix rp, suffix ribu, dan kategori Belanja terbaca', () {
      final result = TransactionParserService.parse('beli baju rp 50 ribu');

      expect(result.length, 1);
      expect(result.first.type, 'expense');
      expect(result.first.amount, 50000);
      expect(result.first.category, 'Belanja');
    });

    test('kategori voice selalu berasal dari daftar kategori form terbaru', () {
      final expense = TransactionParserService.parse('beli kopi 25 ribu');
      final income = TransactionParserService.parse('bonus 1 juta');
      final savingsWord = TransactionParserService.parse('menabung 100 ribu');

      expect(expense.single.category, isIn(Constants.manualExpenseCategories));
      expect(income.single.category, isIn(Constants.incomeCategories));
      expect(savingsWord.single.category, isNot(Constants.savingsCategory));
      expect(
        savingsWord.single.category,
        isIn(Constants.manualExpenseCategories),
      );
    });

    test(
      'input kosong, tanpa nominal, atau nominal nol menghasilkan list kosong',
      () {
        expect(TransactionParserService.parse(''), isEmpty);
        expect(TransactionParserService.parse('halo dunia'), isEmpty);
        expect(TransactionParserService.parse('beli kopi 0'), isEmpty);
        expect(TransactionParserService.parse('beli kopi -5000'), isEmpty);
      },
    );
  });
}
