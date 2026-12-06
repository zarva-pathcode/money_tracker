import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/home/widgets/home_hero_card.dart';
import 'package:money_tracker/features/report/widgets/report_ai_entry_card.dart';
import 'package:money_tracker/features/settings/screens/settings_screen.dart';
import 'package:money_tracker/features/settings/widgets/ai_quota_status_sheet.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/services/savings_service.dart';
import 'package:money_tracker/services/subscription_reminder_service.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_hive_service.dart';

MultiProvider _wrapWithProviders({
  required FakeHiveService hive,
  required SettingsProvider settings,
  required Widget child,
  SubscriptionProvider? subscriptionProvider,
}) {
  final savings = SavingsService(hiveService: hive);
  final expense = ExpenseProvider(hiveService: hive, savingsService: savings);
  final plan = PlanProvider(hiveService: hive, savingsService: savings);
  final budget = BudgetProvider(hiveService: hive, expenseProvider: expense);
  final analysis = AnalysisProvider(expenseProvider: expense);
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
        ),
      );

  final byok = ByokProvider(storage: ByokStorageService());

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<ByokProvider>.value(value: byok),
      ChangeNotifierProvider<ExpenseProvider>.value(value: expense),
      ChangeNotifierProvider<PlanProvider>.value(value: plan),
      ChangeNotifierProvider<BudgetProvider>.value(value: budget),
      ChangeNotifierProvider<AnalysisProvider>.value(value: analysis),
      ChangeNotifierProvider<SubscriptionProvider>.value(value: subscriptions),
    ],
    child: child,
  );
}

void main() {
  group('Penempatan AI & Kontrol Teknis Pengaturan', () {
    testWidgets('HomeHeroCard menampilkan Tanya AI menggantikan Rutin', (
      tester,
    ) async {
      final hive = FakeHiveService();
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );
      var aiTapped = 0;

      await tester.pumpWidget(
        _wrapWithProviders(
          hive: hive,
          settings: settings,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: HomeHeroCard(
                  showKekayaanMode: false,
                  onModeChanged: (_) {},
                  onAddExpenseTap: () {},
                  onScanTap: () {},
                  onSavingsTap: () {},
                  onAiTap: () => aiTapped++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Catat'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Tabung'), findsOneWidget);
      expect(find.text('Tanya AI'), findsOneWidget);
      expect(find.text('Rutin'), findsNothing);

      await tester.tap(find.byKey(const Key('home_ai_action')));
      await tester.pump();
      expect(aiTapped, 1);
    });

    testWidgets(
      'ReportAiEntryCard responsif pada lebar 320px dan TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var tapped = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ReportAiEntryCard(onTap: () => tapped++),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('report_ai_entry_card')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('report_ai_entry_card')));
        await tester.pump();
        expect(tapped, 1);
      },
    );

    testWidgets(
      'SettingsScreen mencabut chat tile dan menampilkan toggle offline + kuota terpisah',
      (tester) async {
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        await settings.recordChatQuota(7);
        await settings.recordOcrQuota(3);

        await tester.pumpWidget(
          _wrapWithProviders(
            hive: hive,
            settings: settings,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SettingsScreen(gatewayConfiguredOverride: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('settings_ai_assistant_tile')),
          findsNothing,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_ai_quota_tile')),
          200,
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('settings_ocr_offline_toggle')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('settings_ai_quota_tile')), findsOneWidget);
        expect(find.text('Chat 7 · Scan 3'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('settings_ocr_offline_toggle')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('settings_ocr_offline_toggle')),
            matching: find.byType(Switch),
          ),
        );
        await tester.pumpAndSettle();
        expect(settings.ocrOfflineOnly, isTrue);

        await tester.tap(find.byKey(const Key('settings_ai_quota_tile')));
        await tester.pumpAndSettle();
        expect(find.text('Status & Kuota AI'), findsWidgets);
        expect(
          find.byKey(const Key('settings_quota_chat_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_quota_ocr_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_quota_manage_byok_button')),
          findsOneWidget,
        );
        expect(find.text('7 tersisa'), findsOneWidget);
        expect(find.text('3 tersisa'), findsOneWidget);
      },
    );

    testWidgets(
      'AiQuotaStatusSheet kuota habis & BYOK aktif bebas overflow di 320px dan TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        await settings.recordChatQuota(0);
        await settings.recordOcrQuota(0);

        var byokOpened = 0;
        await tester.pumpWidget(
          _wrapWithProviders(
            hive: hive,
            settings: settings,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
                child: Builder(
                  builder:
                      (context) => Scaffold(
                        body: Center(
                          child: ElevatedButton(
                            onPressed:
                                () => showAiQuotaStatusSheet(
                                  context,
                                  isGatewayConfigured: true,
                                  onOpenByok: () => byokOpened++,
                                ),
                            child: const Text('Buka'),
                          ),
                        ),
                      ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buka'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Habis (reset besok)'), findsNWidgets(2));
        expect(find.text('Gateway Terhubung'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('settings_quota_manage_byok_button')),
        );
        await tester.tap(
          find.byKey(const Key('settings_quota_manage_byok_button')),
        );
        await tester.pumpAndSettle();
        expect(byokOpened, 1);
      },
    );

    testWidgets('jumlah langganan aktif berasal dari SubscriptionProvider', (
      tester,
    ) async {
      final hive = FakeHiveService();
      for (final key in ['netflix', 'spotify']) {
        await hive.saveSubscription(
          key,
          Subscription(
            key: key,
            title: key,
            category: 'Hiburan',
            amount: 100000,
            frequency: SubscriptionFrequency.monthly,
            nextDueDate: DateTime(2026, 12, 10),
            anchorDay: 10,
            anchorMonth: 12,
          ).toMap(),
        );
      }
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
        ),
      );
      await subscriptionProvider.load();
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          hive: hive,
          settings: settings,
          subscriptionProvider: subscriptionProvider,
          child: const MaterialApp(
            home: SettingsScreen(gatewayConfiguredOverride: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Langganan Rutin'));
      expect(find.text('2 aktif'), findsOneWidget);
    });
  });
}
