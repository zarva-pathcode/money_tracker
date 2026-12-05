import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/shared/widgets/overspend_bottom_sheet.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  PlanItem makePlan(String id, String title, double current) {
    return PlanItem(
      id: id,
      title: title,
      currentAmount: current,
      targetAmount: 1000000,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
    );
  }

  testWidgets(
    'tidak deadlock saat total tabungan lebih kecil dari shortfall & mengembalikan alokasi saat dikonfirmasi',
    (tester) async {
      Map<String, double>? result;
      final plan = makePlan('p1', 'Dana Darurat', 200000);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => ElevatedButton(
                    onPressed: () async {
                      result = await showModalBottomSheet<Map<String, double>>(
                        context: context,
                        isScrollControlled: true,
                        builder:
                            (_) => OverspendBottomSheet(
                              shortfall: 500000,
                              plans: [plan],
                              totalPlansBalance: 200000,
                            ),
                      );
                    },
                    child: const Text('Buka'),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Total tabungan lebih kecil dari kekurangan'),
        findsOneWidget,
      );

      // Alokasi parsial tidak boleh dianggap lunas: aksi harus eksplisit
      // menyebut sisa defisit, bukan "Tarik & Simpan Transaksi".
      expect(find.textContaining('Tarik & Tetap Minus'), findsOneWidget);
      final confirmButton = find.widgetWithText(
        FilledButton,
        'Tarik & Tetap Minus Rp 300.000',
      );
      expect(tester.widget<FilledButton>(confirmButton).onPressed, isNotNull);

      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['p1'], 200000.0);
    },
  );

  testWidgets(
    'alokasi kosong membutuhkan aksi eksplisit "Catat Tanpa Tarik Tabungan"',
    (tester) async {
      Map<String, double>? result;
      final plan = makePlan('p1', 'Dana Darurat', 500000);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => ElevatedButton(
                    onPressed: () async {
                      result = await showModalBottomSheet<Map<String, double>>(
                        context: context,
                        isScrollControlled: true,
                        builder:
                            (_) => OverspendBottomSheet(
                              shortfall: 200000,
                              plans: [plan],
                              totalPlansBalance: 500000,
                            ),
                      );
                    },
                    child: const Text('Buka'),
                  ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      // Uncheck plan agar alokasi menjadi 0.
      await tester.tap(find.text('Dana Darurat'));
      await tester.pumpAndSettle();

      final confirmButton = find.widgetWithText(
        FilledButton,
        'Catat Tanpa Tarik Tabungan',
      );
      expect(tester.widget<FilledButton>(confirmButton).onPressed, isNotNull);

      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, isEmpty);
    },
  );

  testWidgets(
    'tidak menampilkan teks "kurang -Rp" saat input user melebihi shortfall',
    (tester) async {
      final p1 = makePlan('p1', 'Motor', 400000);
      final p2 = makePlan('p2', 'Liburan', 400000);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OverspendBottomSheet(
              shortfall: 200000,
              plans: [p1, p2],
              totalPlansBalance: 800000,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ubah nominal p1 menjadi 300000 sehingga total > shortfall (200000)
      final firstField = find.byType(TextField).first;
      await tester.enterText(firstField, '300000');
      await tester.pumpAndSettle();

      expect(find.textContaining('kurang -'), findsNothing);
      expect(find.textContaining('lebih '), findsOneWidget);
    },
  );
}
