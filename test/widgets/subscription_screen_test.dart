import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/features/settings/screens/subscription_screen.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';
import '../helpers/fake_hive_service.dart';

Subscription _subscription({
  String key = 'netflix',
  String title = 'Netflix',
  double amount = 100000,
  SubscriptionFrequency frequency = SubscriptionFrequency.monthly,
  DateTime? nextDueDate,
  bool isActive = true,
}) {
  return Subscription(
    key: key,
    title: title,
    category: 'Hiburan',
    amount: amount,
    frequency: frequency,
    nextDueDate: nextDueDate ?? DateTime(2026, 12, 10),
    anchorDay: 10,
    anchorMonth: 12,
    isActive: isActive,
  );
}

Future<({Widget app, SubscriptionProvider provider})> _buildApp({
  List<Subscription> subscriptions = const [],
  List<Expense> expenses = const [],
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  final hive = FakeHiveService();
  for (final sub in subscriptions) {
    await hive.saveSubscription(sub.key, sub.toMap());
  }
  for (final expense in expenses) {
    await hive.addExpense(expense);
  }

  final expenseProvider = ExpenseProvider(
    hiveService: hive,
    syncRecentWidget: false,
  );
  final planProvider = PlanProvider(hiveService: hive);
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
      clock: () => DateTime(2026, 12, 6),
    ),
    clock: () => DateTime(2026, 12, 6),
  );
  await subscriptionProvider.load();
  await subscriptionProvider.refreshCandidates(expenseProvider.allExpenses);

  return (
    app: MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: expenseProvider),
        ChangeNotifierProvider.value(value: planProvider),
        ChangeNotifierProvider.value(value: subscriptionProvider),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder:
              (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: const SubscriptionScreen(),
              ),
        ),
      ),
    ),
    provider: subscriptionProvider,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('empty state menampilkan CTA tambah', (tester) async {
    await tester.pumpWidget((await _buildApp()).app);
    await tester.pumpAndSettle();

    expect(find.text('Belum ada langganan'), findsOneWidget);
    expect(find.byKey(const Key('add_subscription_button')), findsOneWidget);
  });

  testWidgets('daftar menampilkan total dan tanggal berikutnya', (
    tester,
  ) async {
    await tester.pumpWidget(
      (await _buildApp(subscriptions: [_subscription()])).app,
    );
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsOneWidget);
    expect(find.textContaining('100.000'), findsWidgets);
    expect(find.textContaining('10'), findsWidgets);
  });

  testWidgets('total tahunan dihitung sebagai rata-rata per bulan', (
    tester,
  ) async {
    await tester.pumpWidget(
      (await _buildApp(
        subscriptions: [
          _subscription(key: 'bulanan', title: 'Bulanan', amount: 100000),
          _subscription(
            key: 'tahunan',
            title: 'Tahunan',
            amount: 1200000,
            frequency: SubscriptionFrequency.yearly,
            nextDueDate: DateTime(2027, 1, 10),
          ),
        ],
      )).app,
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('200.000'), findsWidgets);
  });

  testWidgets('kandidat muncul dan bisa ditinjau', (tester) async {
    final expenses = [
      Expense(
        id: '1',
        title: 'Spotify',
        amount: 86900,
        date: DateTime(2026, 1, 20),
        category: 'Hiburan',
      ),
      Expense(
        id: '2',
        title: 'Spotify',
        amount: 86900,
        date: DateTime(2026, 2, 20),
        category: 'Hiburan',
      ),
      Expense(
        id: '3',
        title: 'Spotify',
        amount: 86900,
        date: DateTime(2026, 3, 20),
        category: 'Hiburan',
      ),
    ];
    await tester.pumpWidget((await _buildApp(expenses: expenses)).app);
    await tester.pumpAndSettle();

    expect(find.textContaining('kandidat'), findsWidgets);
    expect(
      find.byKey(const Key('subscription_review_candidates')),
      findsOneWidget,
    );
  });

  testWidgets('daftar dan kandidat aman di 320px + TextScaler 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      (await _buildApp(
        subscriptions: [_subscription()],
        textScaler: const TextScaler.linear(2.0),
      )).app,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('langganan lewat jatuh tempo menampilkan Terlambat', (
    tester,
  ) async {
    await tester.pumpWidget(
      (await _buildApp(
        subscriptions: [_subscription(nextDueDate: DateTime(2026, 12, 1))],
      )).app,
    );
    await tester.pumpAndSettle();

    expect(find.text('Terlambat'), findsOneWidget);
  });

  testWidgets('langganan pause tetap terlihat dan bisa diaktifkan', (
    tester,
  ) async {
    await tester.pumpWidget(
      (await _buildApp(subscriptions: [_subscription(isActive: false)])).app,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subscription_item_netflix')), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
  });

  testWidgets('batal menandai dibayar tidak mengubah tanggal', (tester) async {
    final data = await _buildApp(subscriptions: [_subscription()]);
    await tester.pumpWidget(data.app);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('subscription_mark_paid_netflix')));
    await tester.pumpAndSettle();
    expect(find.text('Tandai sudah dibayar'), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscription_payment_cancel')));
    await tester.pumpAndSettle();

    expect(
      data.provider.subscriptions.single.nextDueDate,
      DateTime(2026, 12, 10),
    );
  });

  testWidgets('tandai tanpa catat pengeluaran memajukan tanggal', (
    tester,
  ) async {
    final data = await _buildApp(subscriptions: [_subscription()]);
    await tester.pumpWidget(data.app);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('subscription_mark_paid_netflix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription_payment_checkbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('subscription_payment_confirm')));
    await tester.pumpAndSettle();

    final saved = data.provider.subscriptions.single;
    expect(saved.nextDueDate, DateTime(2027, 1, 10));
    expect(saved.lastPaidAt, DateTime(2026, 12, 6));
  });

  testWidgets('catat pengeluaran saat tandai dibayar hanya maju satu siklus', (
    tester,
  ) async {
    final data = await _buildApp(
      subscriptions: [_subscription()],
      expenses: [
        Expense(
          id: 'income',
          title: 'Saldo',
          amount: 1000000,
          date: DateTime(2026, 12, 1),
          category: 'Gaji',
          type: 'income',
        ),
      ],
    );
    await tester.pumpWidget(data.app);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('subscription_mark_paid_netflix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription_payment_confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pumpAndSettle();

    final saved = data.provider.subscriptions.single;
    expect(saved.nextDueDate, DateTime(2027, 1, 10));
    expect(saved.lastPaidAt, DateTime(2026, 12, 6));
  });

  testWidgets('checkbox tercentang membuka AddExpense', (tester) async {
    final data = await _buildApp(subscriptions: [_subscription()]);
    await tester.pumpWidget(data.app);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('subscription_mark_paid_netflix')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription_payment_confirm')));
    await tester.pumpAndSettle();

    expect(find.byType(AddExpenseScreen), findsOneWidget);
  });
}
