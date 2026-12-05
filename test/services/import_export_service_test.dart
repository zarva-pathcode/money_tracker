import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/services/export_service.dart';
import 'package:money_tracker/services/import_service.dart';

void main() {
  group('ExportService & ImportService CSV round-trip dan chaos', () {
    test(
      'round-trip CSV mempertahankan income, expense, planId, waktu, dan emoji',
      () {
        final original = [
          Expense(
            id: 'tx-1',
            title: 'Gaji Bulanan, Bonus',
            amount: 5500000,
            date: DateTime(2026, 11, 25, 9, 15, 30),
            category: 'Gaji',
            type: 'income',
          ),
          Expense(
            id: 'tx-2',
            title: 'Setor Motor 🏍️',
            amount: 750000,
            date: DateTime(2026, 11, 25, 14, 35, 20),
            category: 'Tabungan',
            type: 'expense',
            planId: 'plan-motor',
          ),
        ];

        final csv = ExportService.buildCsvString(original);
        final parsed = ImportService.parseCsvContent(csv);

        expect(parsed.length, 2);
        expect(parsed[0].id, 'tx-1');
        expect(parsed[0].title, 'Gaji Bulanan, Bonus');
        expect(parsed[0].amount, 5500000);
        expect(parsed[0].type, 'income');
        expect(parsed[0].date, DateTime(2026, 11, 25, 9, 15, 30));

        expect(parsed[1].id, 'tx-2');
        expect(parsed[1].title, 'Setor Motor 🏍️');
        expect(parsed[1].type, 'expense');
        expect(parsed[1].planId, 'plan-motor');
        expect(parsed[1].date, DateTime(2026, 11, 25, 14, 35, 20));
      },
    );

    test(
      'chaos CSV: UTF-8 BOM + delimiter ; + format angka 1.500.000,50 + pemasukan',
      () {
        const csvContent =
            '\uFEFFID;Judul;Jumlah;Tanggal;Kategori;Waktu;Tipe\r\n'
            '1;Gaji Pokok;"Rp 1.500.000,50";2026-11-01;Gaji;08:00:00;pemasukan\r\n'
            '2;Kopi Susu;"25.000";2026-11-02;Makanan;10:30:00;expense\r\n';

        final parsed = ImportService.parseCsvContent(csvContent);

        expect(parsed.length, 2);
        expect(parsed[0].amount, closeTo(1500000.50, 0.001));
        expect(parsed[0].type, 'income');
        expect(parsed[1].amount, 25000);
        expect(parsed[1].type, 'expense');
      },
    );

    test(
      'chaos CSV: header Bahasa Inggris urutan acak + tanggal dd/MM/yyyy',
      () {
        const csvContent =
            'Title,Amount,Date,Category,Type\n'
            'Bonus Proyek,"2,500,000.75",20/11/2026,Bonus,income\n';

        final parsed = ImportService.parseCsvContent(csvContent);

        expect(parsed.length, 1);
        expect(parsed.single.id, isNotEmpty);
        expect(parsed.single.title, 'Bonus Proyek');
        expect(parsed.single.amount, closeTo(2500000.75, 0.001));
        expect(parsed.single.date, DateTime(2026, 11, 20));
        expect(parsed.single.type, 'income');
      },
    );

    test(
      'chaos CSV: baris korup (0, negatif, huruf, tanggal rusak) dilewati tanpa crash',
      () {
        const csvContent =
            'ID,Judul,Jumlah,Tanggal,Kategori,Tipe\n'
            'a,Nol,0,2026-11-01,Makanan,expense\n'
            'b,Negatif,-5000,2026-11-01,Makanan,expense\n'
            'c,Huruf,abc,2026-11-01,Makanan,expense\n'
            'd,TanggalRusak,10000,bukan-tanggal,Makanan,expense\n'
            'e,Valid,15000,2026-11-01,Makanan,expense\n';

        final parsed = ImportService.parseCsvContent(csvContent);

        expect(parsed.length, 1);
        expect(parsed.single.id, 'e');
        expect(parsed.single.amount, 15000);
      },
    );

    test('chaos CSV beban tinggi: 10.000 baris ter-parse penuh', () {
      final buf = StringBuffer('ID,Judul,Jumlah,Tanggal,Kategori,Tipe\n');
      for (int i = 0; i < 10000; i++) {
        buf.writeln('id-$i,Transaksi $i,15.000,2026-11-01,Makanan,expense');
      }

      final parsed = ImportService.parseCsvContent(buf.toString());

      expect(parsed.length, 10000);
      expect(parsed.first.amount, 15000);
      expect(parsed.last.id, 'id-9999');
    });

    test('decodeFileBytes menangani UTF-8 BOM + emoji tanpa rusak', () {
      final bytes = [
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode('Kopi ☕ Rp 25.000 — café'),
      ];

      final decoded = ImportService.decodeFileBytes(bytes);

      expect(decoded, 'Kopi ☕ Rp 25.000 — café');
    });
  });

  group('ImportService JSON chaos', () {
    test('BudgetItem tidak valid ditolak aman tanpa AssertionError', () {
      const jsonStr = '''
      {
        "version": 2,
        "expenses": [],
        "plans": [],
        "budgets": [
          {"id": "b1", "category": "Makanan", "limitAmount": 500000, "threshold": 10},
          {"id": "b2", "category": "Belanja", "limitAmount": 300000, "threshold": 250},
          {"id": "b3", "category": "Transportasi", "limitAmount": "Infinity", "threshold": 80},
          {"id": "b4", "category": "Hiburan", "limitAmount": 0, "threshold": 80},
          {"id": "b5", "category": "", "limitAmount": 100000, "threshold": 80},
          {"id": "b6", "category": "Kesehatan", "limitAmount": 100000, "alertThreshold": 150}
        ]
      }
      ''';

      final result = ImportService.parseJsonContent(jsonStr);

      expect(result.budgets, isEmpty);
    });

    test(
      'Plan dan Budget valid tetap diimpor, termasuk alias alertThreshold',
      () {
        const jsonStr = '''
      {
        "version": 2,
        "expenses": [],
        "plans": [
          {"id": "p1", "name": "Motor", "targetAmount": 1000000, "currentAmount": 100000}
        ],
        "budgets": [
          {"id": "b1", "category": "Makanan", "limitAmount": 500000, "alertThreshold": 75}
        ]
      }
      ''';

        final result = ImportService.parseJsonContent(jsonStr);

        expect(result.plans.length, 1);
        expect(result.plans.single.title, 'Motor');
        expect(result.budgets.length, 1);
        expect(result.budgets.single.threshold, 75);
      },
    );

    test('Plan dengan target NaN atau currentAmount negatif ditolak', () {
      const jsonStr = '''
      {
        "version": 2,
        "expenses": [],
        "plans": [
          {"id": "p1", "title": "NaN", "targetAmount": "NaN", "currentAmount": 0},
          {"id": "p2", "title": "Minus", "targetAmount": 1000000, "currentAmount": -50},
          {"id": "", "title": "Tanpa ID", "targetAmount": 1000000, "currentAmount": 0}
        ],
        "budgets": []
      }
      ''';

      final result = ImportService.parseJsonContent(jsonStr);

      expect(result.plans, isEmpty);
    });

    test('JSON rusak melempar FormatException', () {
      expect(
        () => ImportService.parseJsonContent('{rusak'),
        throwsFormatException,
      );
    });
  });
}
