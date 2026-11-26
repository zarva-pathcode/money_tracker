import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:image/image.dart' as img;
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/recent_widget_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/ocr_service.dart';
import 'package:money_tracker/services/transaction_parser_service.dart';
import 'package:money_tracker/services/voice_transaction_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RecentWidgetProvider.buildPayload', () {
    test('periodExpenses hanya menghitung pengeluaran operasional periode (bukan saldo)',
        () {
      final now = DateTime(2026, 11, 20);
      final expenses = [
        Expense(
          id: 'inc-1',
          title: 'Gaji',
          amount: 5000000,
          date: DateTime(2026, 11, 1),
          category: 'Gaji',
          type: 'income',
        ),
        Expense(
          id: 'exp-1',
          title: 'Makan',
          amount: 120000,
          date: DateTime(2026, 11, 10),
          category: 'Makanan',
          type: 'expense',
        ),
        Expense(
          id: 'sav-1',
          title: 'Tabungan: Motor',
          amount: 500000,
          date: DateTime(2026, 11, 12),
          category: 'Tabungan',
          type: 'expense',
          planId: 'p1',
        ),
        Expense(
          id: 'exp-old',
          title: 'Bulan Lalu',
          amount: 300000,
          date: DateTime(2026, 10, 15),
          category: 'Belanja',
          type: 'expense',
        ),
        for (int i = 0; i < 12; i++)
          Expense(
            id: 'extra-$i',
            title: 'Jajan $i',
            amount: 10000,
            date: DateTime(2026, 11, 15, 0, i),
            category: 'Makanan',
            type: 'expense',
          ),
      ];

      final payload = RecentWidgetProvider.buildPayload(
        expenses,
        payDay: 1,
        now: now,
      );

      // Saldo all-time: 5.000.000 - (120.000 + 500.000 + 300.000 + 120.000) = 3.960.000
      expect(payload.balance, 3960000);
      // Pengeluaran periode Nov (exclude Tabungan & bulan Okt): 120.000 + 120.000 = 240.000
      expect(payload.periodExpenses, 240000);
      // Maks 10 transaksi terbaru
      expect(payload.recent.length, 10);
      expect(payload.recent.first.id, 'extra-11');
    });
  });

  group('OcrService chaos (gambar korup & kecil)', () {
    test('adaptiveThreshold aman pada gambar 0x0 tanpa division by zero', () {
      final zeroImg = img.Image(width: 0, height: 0);
      final out = OcrService.adaptiveThreshold(zeroImg);
      expect(out.width, 0);
      expect(out.height, 0);
    });

    test('ensureMinWidth melakukan upscale gambar < 1000px dan aman di 0x0', () {
      final small = img.Image(width: 200, height: 100);
      final upscaled = OcrService.ensureMinWidth(small);
      expect(upscaled.width, greaterThanOrEqualTo(1000));

      final zeroImg = img.Image(width: 0, height: 0);
      expect(OcrService.ensureMinWidth(zeroImg).width, 0);
    });
  });

  group('NotificationService ID resolver (anti double-offset)', () {
    test('reminder ID tetap di rentang 100-199 baik input 101 maupun 1', () {
      expect(NotificationService.resolveReminderNotificationId(101), 101);
      expect(NotificationService.resolveReminderNotificationId(104), 104);
      expect(NotificationService.resolveReminderNotificationId(1), 101);
    });

    test('budget alert ID tetap di rentang 200+ baik input 200 maupun 0', () {
      expect(NotificationService.resolveBudgetAlertNotificationId(200), 200);
      expect(NotificationService.resolveBudgetAlertNotificationId(205), 205);
      expect(NotificationService.resolveBudgetAlertNotificationId(0), 200);
    });
  });

  group('Voice batch atomik (chaos)', () {
    test('buildExpenses menghasilkan ID unik & addAllExpenses gagal atomik (0 parsial)',
        () async {
      final hive = FakeHiveService();
      final expenseProvider = ExpenseProvider(hiveService: hive);

      final parsed = [
        ParsedTransaction(
          type: 'expense',
          description: 'Kopi',
          amount: 20000,
          category: 'Makanan',
        ),
        ParsedTransaction(
          type: 'expense',
          description: 'Parkir',
          amount: 5000,
          category: 'Transportasi',
        ),
      ];

      final expenses = VoiceTransactionService.buildExpenses(parsed);
      expect(expenses.length, 2);
      expect(expenses[0].id, isNot(equals(expenses[1].id)));

      // Simulasi gagal tulis Hive pada batch simpan voice
      hive.failAfterWrites = 0;
      await expectLater(
        () => expenseProvider.addAllExpenses(expenses),
        throwsA(isA<HiveError>()),
      );
      expect(hive.getAllExpenses(), isEmpty);
    });
  });
}
