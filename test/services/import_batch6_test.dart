import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/import_service.dart';

void main() {
  group('Batch 6 validasi tanggal impor', () {
    String csv(String date) =>
        'ID,Judul,Jumlah,Tanggal,Kategori,Tipe\n'
        'a,Transaksi,15000,$date,Makanan,expense\n';

    test('31/02/2026 dan 31/04/2026 ditolak, bukan dinormalisasi', () {
      expect(ImportService.parseCsvContent(csv('31/02/2026')), isEmpty);
      expect(ImportService.parseCsvContent(csv('31/04/2026')), isEmpty);
      expect(ImportService.parseCsvContent(csv('2026-02-31')), isEmpty);
    });

    test('29/02/2024 diterima, 29/02/2025 ditolak', () {
      final leap = ImportService.parseCsvContent(csv('29/02/2024'));
      expect(leap, hasLength(1));
      expect(leap.single.date, DateTime(2024, 2, 29));

      expect(ImportService.parseCsvContent(csv('29/02/2025')), isEmpty);
    });

    test('JSON tanggal ISO mustahil ditolak, bukan dinormalisasi', () {
      const json = '''
      {
        "expenses": [
          {"id":"a","title":"Rusak","amount":15000,"date":"2026-02-31","category":"Makanan","type":"expense"},
          {"id":"b","title":"Valid","amount":15000,"date":"2026-02-28","category":"Makanan","type":"expense"}
        ]
      }
      ''';
      final result = ImportService.parseJsonContent(json);
      expect(result.expenses.map((e) => e.id), ['b']);
    });
  });

  group('Batch 6 pembulatan nominal impor', () {
    test('CSV 12500.50 dibulatkan sekali ke 12501', () {
      const content =
          'ID,Judul,Jumlah,Tanggal,Kategori,Tipe\n'
          'a,Kopi,12500.50,2026-11-01,Makanan,expense\n';
      final parsed = ImportService.parseCsvContent(content);
      expect(parsed.single.amount, 12501);
    });

    test('JSON amount dan nominal plan/budget dibulatkan eksplisit', () {
      const json = '''
      {
        "expenses": [
          {"id":"e1","title":"Kopi","amount":12500.50,"date":"2026-11-01","category":"Makanan","type":"expense"}
        ],
        "plans": [
          {"id":"p1","title":"Motor","targetAmount":1000000.50,"currentAmount":500.50}
        ],
        "budgets": [
          {"id":"b1","category":"Makanan","limitAmount":750000.50,"threshold":80}
        ]
      }
      ''';
      final result = ImportService.parseJsonContent(json);

      expect(result.expenses.single.amount, 12501);
      expect(result.plans.single.targetAmount, 1000001);
      expect(result.plans.single.currentAmount, 501);
      expect(result.budgets.single.limitAmount, 750001);
    });
  });
}
