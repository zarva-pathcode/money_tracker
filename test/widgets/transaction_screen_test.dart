import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/features/transaction/screens/edit_expense_screen.dart';
import 'package:money_tracker/features/transaction/widgets/category_picker.dart';
import 'package:money_tracker/features/transaction/widgets/transaction_options_card.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_hive_service.dart';

Widget _buildTestApp({
  required FakeHiveService hive,
  required Widget home,
  SubscriptionProvider? subscriptionProvider,
}) {
  final expenseProvider = ExpenseProvider(hiveService: hive);
  final planProvider = PlanProvider(hiveService: hive);
  final settingsProvider = SettingsProvider(hiveService: hive);
  final subscriptions =
      subscriptionProvider ??
      SubscriptionProvider(
        hiveService: hive,
        reminderService: SubscriptionReminderService(
          hiveService: hive,
          scheduleOneShot:
              ({
                required int id,
                required String title,
                required String body,
                required DateTime dateTime,
              }) async => NotificationScheduleResult.success,
          cancelScheduled: (_) async {},
          clock: () => DateTime(2026, 12, 6),
        ),
      );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: expenseProvider),
      ChangeNotifierProvider.value(value: planProvider),
      ChangeNotifierProvider.value(value: settingsProvider),
      ChangeNotifierProvider.value(value: subscriptions),
    ],
    child: MaterialApp(theme: ThemeData(useMaterial3: true), home: home),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('Chaos Test — Catat Transaksi (1-Tap Switch, Options Card & Hive)', () {
    testWidgets(
      'Switch 1-tap membalik Pengeluaran <-> Pemasukan, sinkron kategori, dan mereset Bayar dari Tabungan',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        final hive = FakeHiveService();
        await hive.addPlan(
          PlanItem(
            id: 'goal-1',
            title: 'Dana Darurat',
            targetAmount: 1000000,
            currentAmount: 500000,
            colorValue: 0xFF2563FF,
            iconCodePoint: 0xe3b2,
            targetDate: DateTime(2027, 1, 1),
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(hive: hive, home: const AddExpenseScreen()),
        );
        await tester.pumpAndSettle();

        // Aktifkan Bayar dari Tabungan
        await tester.ensureVisible(find.text('Bayar dari Tabungan'));
        await tester.tap(find.text('Bayar dari Tabungan'));
        await tester.pumpAndSettle();
        expect(find.byType(DropdownButtonFormField<PlanItem>), findsOneWidget);

        // Ketuk tombol switch 1-tap Pengeluaran -> Pemasukan
        await tester.ensureVisible(find.text('Pengeluaran'));
        await tester.tap(find.text('Pengeluaran'));
        await tester.pumpAndSettle();

        expect(find.text('Pemasukan'), findsOneWidget);
        expect(find.text('Simpan Pemasukan'), findsOneWidget);
        expect(find.text('Gaji'), findsOneWidget);
        expect(find.byType(TransactionOptionsCard), findsNothing);

        // Ketuk kembali ke Pengeluaran: opsi Bayar dari Tabungan harus ter-reset
        await tester.tap(find.text('Pemasukan'));
        await tester.pumpAndSettle();

        expect(find.text('Pengeluaran'), findsOneWidget);
        expect(find.byType(TransactionOptionsCard), findsOneWidget);
        expect(find.byType(DropdownButtonFormField<PlanItem>), findsNothing);
      },
    );

    testWidgets(
      'Layar sempit 320x640 dengan nominal besar & nama goal panjang tidak overflow',
      (tester) async {
        _setViewport(tester, const Size(320, 640));
        final hive = FakeHiveService();
        await hive.addPlan(
          PlanItem(
            id: 'goal-long',
            title: 'Tabungan Dana Darurat Keluarga Jangka Panjang 2026',
            targetAmount: 50000000,
            currentAmount: 12500000,
            colorValue: 0xFF2563FF,
            iconCodePoint: 0xe3b2,
            targetDate: DateTime(2027, 12, 31),
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(
            hive: hive,
            home: const AddExpenseScreen(preFilledAmount: 999999999999),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Bayar dari Tabungan'));
        await tester.tap(find.text('Bayar dari Tabungan'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Langganan Rutin'));
        await tester.tap(find.text('Langganan Rutin'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.text('Rp 999.999.999.999', skipOffstage: false),
          findsOneWidget,
        );
      },
    );

    testWidgets('Form manual tidak menampilkan kategori Tabungan', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final hive = FakeHiveService();

      await tester.pumpWidget(
        _buildTestApp(hive: hive, home: const AddExpenseScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tabungan'), findsNothing);
      expect(find.text('Makanan'), findsOneWidget);
    });

    testWidgets(
      'Bayar dari Tabungan melebihi saldo menampilkan konfirmasi split',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        final hive = FakeHiveService();
        await hive.addExpense(
          Expense(
            id: 'income-1',
            title: 'Gaji',
            amount: 1000000,
            date: DateTime(2026, 12, 1),
            category: 'Gaji',
            type: 'income',
          ),
        );
        await hive.addPlan(
          PlanItem(
            id: 'goal-1',
            title: 'Motor',
            targetAmount: 5000000,
            currentAmount: 300000,
            colorValue: 0xFF2563FF,
            iconCodePoint: 0xe3b2,
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(hive: hive, home: const AddExpenseScreen()),
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < 5; i++) {
          await tester.tap(find.text('+100rb'));
          await tester.pump();
        }

        await tester.ensureVisible(find.text('Bayar dari Tabungan'));
        await tester.tap(find.text('Bayar dari Tabungan'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan Pengeluaran'));
        await tester.tap(find.text('Simpan Pengeluaran'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('split_confirm_button')), findsOneWidget);
        expect(find.textContaining('Bayar Split'), findsWidgets);

        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        expect(hive.getAllExpenses().length, 1);
        expect(hive.getAllPlans().single.currentAmount, 300000);
      },
    );

    testWidgets('Edit mutasi tabungan mengunci tipe dan kategori', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final hive = FakeHiveService();
      final savingsExpense = Expense(
        id: 'savings-1',
        title: 'Setor Motor',
        amount: 100000,
        date: DateTime(2026, 12, 1),
        category: 'Tabungan',
        type: 'expense',
        planId: 'goal-1',
      );

      await tester.pumpWidget(
        _buildTestApp(
          hive: hive,
          home: EditExpenseScreen(
            expense: savingsExpense,
            onSave: (_, _, _) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CategoryPicker), findsNothing);
      expect(find.text('Pengeluaran'), findsNothing);
      expect(find.text('Mutasi tabungan · Setoran'), findsOneWidget);
    });

    testWidgets(
      'Tanggal OCR dipakai untuk transaksi tanpa memindahkan filter bulan',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        final hive = FakeHiveService();
        await hive.addExpense(
          Expense(
            id: 'saldo-awal',
            title: 'Saldo awal',
            amount: 2000000,
            date: DateTime(2025, 3, 1),
            category: 'Gaji',
            type: 'income',
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(
            hive: hive,
            home: Builder(
              builder:
                  (context) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed:
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => AddExpenseScreen(
                                      preFilledAmount: 15000,
                                      preFilledNote: 'Struk',
                                      preSelectedCategory: 'Belanja',
                                      preFilledDate: DateTime(2025, 3, 10),
                                    ),
                              ),
                            ),
                        child: const Text('Buka Form'),
                      ),
                    ),
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buka Form'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan Pengeluaran'));
        await tester.tap(find.text('Simpan Pengeluaran'));
        await tester.pumpAndSettle();

        final provider = Provider.of<ExpenseProvider>(
          tester.element(find.text('Buka Form')),
          listen: false,
        );
        final now = DateTime.now();
        expect(provider.selectedMonthFilter, MonthFilter.values[now.month - 1]);
        expect(provider.selectedYear, now.year);

        final saved =
            hive
                .getAllExpenses()
                .where((e) => e.type == 'expense' && e.amount == 15000)
                .single;
        expect(saved.date.year, 2025);
        expect(saved.date.month, 3);
        expect(saved.date.day, 10);
      },
    );

    testWidgets('Tap ganda Simpan Pengeluaran hanya menulis satu transaksi', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'saldo-awal',
          title: 'Saldo awal',
          amount: 2000000,
          date: DateTime(2026, 12, 1),
          category: 'Gaji',
          type: 'income',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          hive: hive,
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AddExpenseScreen(),
                            ),
                          ),
                      child: const Text('Buka Form'),
                    ),
                  ),
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('+100rb'));
        await tester.pump();
      }

      // Panggil handler dua kali tanpa pump di antaranya: guard sinkron
      // harus menolak submit ke-2.
      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      button.onPressed!();
      button.onPressed!();
      await tester.pumpAndSettle();

      final expenses =
          hive.getAllExpenses().where((e) => e.type == 'expense').toList();
      expect(expenses.length, 1);
      expect(expenses.single.amount, 500000);
    });

    testWidgets(
      'Kegagalan penulisan Hive saat simpan transaksi menampilkan pesan aman tanpa crash',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        final hive = FakeHiveService();
        await hive.addExpense(
          Expense(
            id: 'saldo-awal',
            title: 'Saldo awal',
            amount: 100000,
            date: DateTime(2026, 12, 1),
            category: 'Gaji',
            type: 'income',
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(hive: hive, home: const AddExpenseScreen()),
        );
        await tester.pumpAndSettle();

        // Isi nominal via pill cepat +50rb
        await tester.tap(find.text('+50rb'));
        await tester.pump();

        // Paksa kegagalan Hive tepat sebelum simpan
        hive.failAfterWrites = 0;

        await tester.tap(find.text('Simpan Pengeluaran'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.text('Gagal menyimpan transaksi. Silakan coba lagi.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('toggle langganan menyimpan model Subscription baru', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'saldo-awal',
          title: 'Saldo awal',
          amount: 1000000,
          date: DateTime(2026, 12, 1),
          category: 'Gaji',
          type: 'income',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          hive: hive,
          home: const AddExpenseScreen(
            preFilledAmount: 10000,
            preFilledNote: 'Netflix',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Langganan Rutin'));
      await tester.tap(find.text('Langganan Rutin'));
      await tester.pump();
      await tester.tap(find.text('Simpan Pengeluaran'));
      await tester.pumpAndSettle();

      final saved = hive.getAllSubscriptions()['netflix'];
      expect(saved, isNotNull);
      expect(saved!['frequency'], 'monthly');
      expect(saved['isConfirmed'], isTrue);
      expect(saved['reminderEnabled'], isTrue);
    });

    testWidgets('toggle langganan pada 28 Feb mempertahankan anchor 31', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'saldo-awal',
          title: 'Saldo awal',
          amount: 1000000,
          date: DateTime(2026, 2, 1),
          category: 'Gaji',
          type: 'income',
        ),
      );
      await hive.saveSubscription(
        'hosting',
        Subscription(
          key: 'hosting',
          title: 'Hosting',
          category: 'Lainnya',
          amount: 150000,
          frequency: SubscriptionFrequency.monthly,
          nextDueDate: DateTime(2026, 2, 28),
          anchorDay: 31,
          anchorMonth: 1,
        ).toMap(),
      );
      final subscriptionProvider = SubscriptionProvider(
        hiveService: hive,
        reminderService: SubscriptionReminderService(
          hiveService: hive,
          scheduleOneShot:
              ({
                required int id,
                required String title,
                required String body,
                required DateTime dateTime,
              }) async => NotificationScheduleResult.success,
          cancelScheduled: (_) async {},
          clock: () => DateTime(2026, 2, 28),
        ),
        clock: () => DateTime(2026, 2, 28),
      );
      await subscriptionProvider.load();

      await tester.pumpWidget(
        _buildTestApp(
          hive: hive,
          subscriptionProvider: subscriptionProvider,
          home: AddExpenseScreen(
            preFilledAmount: 150000,
            preFilledNote: 'Hosting',
            preFilledDate: DateTime(2026, 2, 28),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Pengeluaran'));
      await tester.pumpAndSettle();

      final saved = hive.getAllSubscriptions()['hosting'];
      expect(saved, isNotNull);
      expect(saved!['anchorDay'], 31);
      expect(saved['nextDueDate'], DateTime(2026, 3, 31).toIso8601String());
    });

    testWidgets('simpan transaksi mengembalikan true ke pemanggil', (
      tester,
    ) async {
      _setViewport(tester, const Size(390, 844));
      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'saldo-awal',
          title: 'Saldo awal',
          amount: 1000000,
          date: DateTime(2026, 12, 1),
          category: 'Gaji',
          type: 'income',
        ),
      );
      bool? result;

      await tester.pumpWidget(
        _buildTestApp(
          hive: hive,
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        result = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder:
                                (_) => const AddExpenseScreen(
                                  preFilledAmount: 10000,
                                ),
                          ),
                        );
                      },
                      child: const Text('Buka'),
                    ),
                  ),
                ),
          ),
        ),
      );
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Pengeluaran'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
    });

    testWidgets(
      'nominal di atas batas aman ditolak dengan pesan ramah tanpa menyimpan',
      (tester) async {
        _setViewport(tester, const Size(320, 640));
        final hive = FakeHiveService();

        await tester.pumpWidget(
          _buildTestApp(
            hive: hive,
            home: const AddExpenseScreen(
              preFilledAmount: 1000000000000,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan Pengeluaran'));
        await tester.tap(find.text('Simpan Pengeluaran'));
        await tester.pump();

        expect(find.textContaining('terlalu besar'), findsOneWidget);
        expect(hive.getAllExpenses(), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
