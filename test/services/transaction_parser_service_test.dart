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

    test(
      'filler percakapan awal/akhir dibersihkan, frasa makan siang utuh',
      () {
        final result = TransactionParserService.parse(
          'eh tolong catat beli makan siang 25 ribu ya',
        );

        expect(result.length, 1);
        expect(result.single.amount, 25000);
        expect(result.single.category, 'Makanan');
        expect(result.single.description, 'Makan siang');
      },
    );

    test(
      'filler tidak memotong nama merchant atau satuan di tengah kalimat',
      () {
        final merchant = TransactionParserService.parse(
          'coba beli kopi mas joko 25rb dong',
        );
        final trailing = TransactionParserService.parse(
          'beli baju kak 50 ribu',
        );

        expect(merchant.single.amount, 25000);
        expect(merchant.single.description, 'Kopi mas joko');
        expect(trailing.single.amount, 50000);
        expect(trailing.single.description, 'Baju');
      },
    );

    test(
      'menolak ucapan non-transaksi dan angka tanpa konteks uang',
      () {
        const samples = <String>[
          'halo tes satu dua tiga',
          'besok hujan gak ya',
          'ketemuan jam 8 malam',
          'cek sound',
          'nomor 2000',
          'halo tes 2000',
          'nomor 25.000',
          'halo 25.000',
        ];

        for (final sample in samples) {
          expect(
            TransactionParserService.parse(sample),
            isEmpty,
            reason: 'Sample harus ditolak: "$sample"',
          );
        }
      },
    );

    test('input transaksi valid yang ringkas tetap lulus', () {
      final makan = TransactionParserService.parse('beli makan siang 25 ribu');
      final gaji = TransactionParserService.parse('gaji 5 juta');
      final parkir = TransactionParserService.parse('parkir 2000');
      final kopi = TransactionParserService.parse('kopi 18rb');

      expect(makan.single.amount, 25000);
      expect(makan.single.category, 'Makanan');
      expect(gaji.single.amount, 5000000);
      expect(gaji.single.type, 'income');
      expect(parkir.single.amount, 2000);
      expect(kopi.single.amount, 18000);
      expect(kopi.single.category, 'Makanan');
    });
  });
}
