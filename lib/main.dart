import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';
import 'models/budget_item.dart';
import 'providers/ai_chat_provider.dart';
import 'providers/analysis_provider.dart';
import 'providers/byok_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/financial_plan_provider.dart';
import 'providers/plan_provider.dart';
import 'providers/budget_provider.dart';
import 'features/planner/screens/financial_planner_wizard_screen.dart';
import 'features/shell/screens/main_screen.dart';
import 'features/shell/screens/startup_error_app.dart';
import 'features/settings/screens/onboarding_screen.dart';
import 'services/agentic_plan_executor.dart';
import 'services/ai_chat_history_service.dart';
import 'services/ai_gateway_config.dart';
import 'services/backup_restore_service.dart';
import 'services/byok_storage_service.dart';
import 'services/device_identity_service.dart';
import 'services/financial_plan_storage_service.dart';
import 'services/gateway_ai_service.dart';
import 'services/gateway_ocr_service.dart';
import 'services/gateway_planner_service.dart';
import 'services/hive_service.dart';
import 'services/hybrid_ocr_service.dart';
import 'services/initial_planner_flow_resolver.dart';
import 'services/local_ocr_service.dart';
import 'services/receipt_ocr_service.dart';
import 'services/savings_service.dart';
import 'services/notification_service.dart';
import 'providers/settings_provider.dart';
import 'providers/subscription_provider.dart';
import 'providers/widget_provider.dart';
import 'services/subscription_reminder_service.dart';
import 'package:home_widget/home_widget.dart';
import 'features/transaction/screens/add_expense_screen.dart';
import 'services/dictionary_service.dart';
import 'services/demo_data_seeder.dart';
import 'utils/ai_financial_context.dart';
import 'utils/app_logger.dart';
import 'utils/deep_link_router.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
Uri? pendingWidgetUri;
void Function()? onWidgetVoiceTrigger;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    AppLogger.error(
      'FLUTTER',
      details.exceptionAsString(),
      details.exception,
      details.stack,
    );
    FlutterError.presentError(details);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    AppLogger.error('PLATFORM', 'Uncaught async error', error, stack);
    return false;
  };
  AppLogger.info('APP', 'Starting money_tracker');
  await bootstrapApp();
}

/// Inisialisasi aplikasi dengan pemisahan kegagalan kritis dan non-kritis.
///
/// Hive bersifat kritis: bila gagal, tampilkan [StartupErrorApp]. Notifikasi,
/// kamus, locale, dan orientasi bersifat best-effort agar aplikasi tetap bisa
/// dibuka saat plugin sedang bermasalah.
Future<void> bootstrapApp({HiveService Function()? hiveServiceFactory}) async {
  final hiveService = (hiveServiceFactory ?? HiveService.new)();
  try {
    await hiveService.init();
    await DemoDataSeeder.seedIfEnabled(hiveService);
    AppLogger.info('STARTUP', 'Hive siap');
  } catch (error, stackTrace) {
    AppLogger.error(
      'STARTUP',
      'Inisialisasi Hive/data demo gagal',
      error,
      stackTrace,
    );
    runApp(StartupErrorApp(onRetry: bootstrapApp));
    return;
  }

  await _runNonCriticalInit('notifikasi', () async {
    await NotificationService.init();
    await NotificationService.requestAndCheckPermission();
  });
  await _runNonCriticalInit(
    'locale Indonesia',
    () => initializeDateFormatting('id_ID', null),
  );
  await _runNonCriticalInit('kamus', () async {
    DictionaryService.instance.setHiveService(hiveService);
    await DictionaryService.instance.init();
  });
  await _runNonCriticalInit(
    'orientasi layar',
    () => SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
  );

  bool isFirstTime;
  try {
    isFirstTime = hiveService.isFirstTime();
  } catch (error, stackTrace) {
    AppLogger.error(
      'STARTUP',
      'Gagal membaca status onboarding',
      error,
      stackTrace,
    );
    runApp(StartupErrorApp(onRetry: bootstrapApp));
    return;
  }

  bool showInitialPlanner;
  try {
    showInitialPlanner =
        await InitialPlannerFlowResolver(
          hiveService: hiveService,
          storage: FinancialPlanStorageService(),
        ).shouldShowPlannerOnboarding();
  } catch (error, stackTrace) {
    AppLogger.warn(
      'STARTUP',
      'Gagal menentukan alur planner awal, lanjut ke beranda',
      error,
    );
    AppLogger.debug('STARTUP', stackTrace.toString());
    showInitialPlanner = false;
  }

  runApp(
    MyApp(
      isFirstTime: isFirstTime,
      showInitialPlanner: showInitialPlanner,
      hiveService: hiveService,
    ),
  );
}

Future<void> _runNonCriticalInit(
  String label,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error, stackTrace) {
    AppLogger.warn('STARTUP', 'Inisialisasi non-kritis "$label" gagal', error);
    AppLogger.debug('STARTUP', stackTrace.toString());
  }
}

class MyApp extends StatefulWidget {
  final bool isFirstTime;
  final bool showInitialPlanner;
  final HiveService hiveService;

  const MyApp({
    super.key,
    required this.isFirstTime,
    required this.showInitialPlanner,
    required this.hiveService,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<Uri?>? _widgetClickSubscription;

  @override
  void initState() {
    super.initState();
    _setupHomeWidget();
  }

  void _setupHomeWidget() {
    _widgetClickSubscription = HomeWidget.widgetClicked.listen(
      _handleWidgetClick,
    );
    HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetClick);
  }

  @override
  void dispose() {
    _widgetClickSubscription?.cancel();
    _widgetClickSubscription = null;
    super.dispose();
  }

  void _handleWidgetClick(Uri? uri) {
    final action = DeepLinkRouter.parse(uri);
    switch (action.type) {
      case DeepLinkActionType.home:
        return;
      case DeepLinkActionType.startVoice:
        if (navigatorKey.currentState == null) {
          pendingWidgetUri = uri;
          return;
        }
        final trigger = onWidgetVoiceTrigger;
        if (trigger != null) {
          trigger();
        } else {
          pendingWidgetUri = uri;
        }
        return;
      case DeepLinkActionType.addTransaction:
        if (navigatorKey.currentState == null) {
          pendingWidgetUri = uri;
          return;
        }
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder:
                (context) =>
                    AddExpenseScreen(preSelectedCategory: action.category),
          ),
        );
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hs = widget.hiveService;
    final savingsService = SavingsService(hiveService: hs);
    final identity = DeviceIdentityService(hiveService: hs);
    final subscriptionReminderService = SubscriptionReminderService(
      hiveService: hs,
      scheduleOneShot: NotificationService.scheduleOneShot,
      cancelScheduled: NotificationService.cancelScheduledNotification,
    );
    late final ByokProvider byokProvider;
    final gatewayAi = GatewayAiService(
      baseUrl: AiGatewayConfig.baseUrl,
      appToken: AiGatewayConfig.appToken,
      deviceIdProvider: identity.getOrCreate,
      getByokConfig: () => byokProvider.config,
    );
    byokProvider = ByokProvider(
      storage: ByokStorageService(),
      verifier: gatewayAi.verifyByok,
    );
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ByokProvider>(create: (_) => byokProvider),
        ChangeNotifierProvider(
          create:
              (_) =>
                  PlanProvider(hiveService: hs, savingsService: savingsService),
        ),
        ChangeNotifierProvider(
          create:
              (ctx) => ExpenseProvider(
                hiveService: hs,
                savingsService: savingsService,
                onPlanDataChanged: () => ctx.read<PlanProvider>().reload(),
              ),
        ),
        ChangeNotifierProvider(
          create: (_) {
            final provider = SubscriptionProvider(
              hiveService: hs,
              reminderService: subscriptionReminderService,
            );
            unawaited(provider.load());
            return provider;
          },
        ),
        ChangeNotifierProvider(
          create:
              (ctx) => AnalysisProvider(
                expenseProvider: ctx.read<ExpenseProvider>(),
              ),
        ),
        ChangeNotifierProvider(
          create:
              (ctx) => BudgetProvider(
                hiveService: hs,
                expenseProvider: ctx.read<ExpenseProvider>(),
              ),
        ),
        ChangeNotifierProvider(
          create:
              (ctx) => SettingsProvider(
                hiveService: hs,
                onPeriodStartDayChanged:
                    () => ctx.read<ExpenseProvider>().syncRecentWidget(),
                hasActiveSubscriptionReminder:
                    () => ctx.read<SubscriptionProvider>().hasActiveReminders,
              ),
        ),
        ChangeNotifierProvider(
          create:
              (ctx) => FinancialPlanProvider(
                storage: FinancialPlanStorageService(),
                aiService: GatewayPlannerService(
                  baseUrl: AiGatewayConfig.baseUrl,
                  appToken: AiGatewayConfig.appToken,
                  deviceIdProvider: identity.getOrCreate,
                  getByokConfig: () => byokProvider.config,
                  onQuotaSnapshot:
                      (quota, limit) => unawaited(
                        ctx.read<SettingsProvider>().recordChatQuota(
                          quota,
                          quotaLimit: limit,
                        ),
                      ),
                ),
                onApplySavingsGoal:
                    (input) => ctx
                        .read<PlanProvider>()
                        .syncFinancialPlannerGoal(input),
                onApplyCategoryBudgets: (categoryBudgets) async {
                  final bp = ctx.read<BudgetProvider>();
                  for (final entry in categoryBudgets.entries) {
                    final existing =
                        bp.budgets
                            .where(
                              (b) =>
                                  BudgetProvider.normalizeCategory(
                                    b.category,
                                  ) ==
                                  BudgetProvider.normalizeCategory(entry.key),
                            )
                            .firstOrNull;
                    if (entry.value <= 0) {
                      if (existing != null) {
                        await bp.deleteBudget(existing.id);
                      }
                      continue;
                    }
                    if (existing != null) {
                      await bp.updateBudget(
                        BudgetItem(
                          id: existing.id,
                          category: existing.category,
                          limitAmount: entry.value.toDouble(),
                          threshold: existing.threshold,
                          granularity: 'monthly',
                        ),
                      );
                    } else {
                      await bp.addBudget(
                        BudgetItem(
                          id:
                              'plan_${entry.key}_${DateTime.now().microsecondsSinceEpoch}',
                          category: entry.key,
                          limitAmount: entry.value.toDouble(),
                          threshold: 80.0,
                          granularity: 'monthly',
                        ),
                      );
                    }
                  }
                },
              ),
        ),
        Provider<AgenticPlanExecutor>(
          create:
              (ctx) => AgenticPlanExecutor(
                financialPlanProvider: ctx.read<FinancialPlanProvider>(),
                budgetProvider: ctx.read<BudgetProvider>(),
                planProvider: ctx.read<PlanProvider>(),
                subscriptionProvider: ctx.read<SubscriptionProvider>(),
              ),
        ),
        ChangeNotifierProvider(
          create: (ctx) {
            return AiChatProvider(
              aiService: gatewayAi,
              historyService: AiChatHistoryService(),
              onQuotaSnapshot:
                  (quota, limit) => unawaited(
                    ctx.read<SettingsProvider>().recordChatQuota(
                      quota,
                      quotaLimit: limit,
                    ),
                  ),
              financialContextBuilder: () {
                final analysis = ctx.read<AnalysisProvider>();
                final settings = ctx.read<SettingsProvider>();
                final payDay = settings.periodStartDay;
                final flow = analysis.getPeriodOperationalFlow(payDay);
                return buildAiFinancialContext(
                  periodStartDay: payDay,
                  availableCash: analysis.availableCash,
                  periodIncome: flow.income,
                  periodExpense: flow.expenses,
                  categoryTotals: analysis.getCategoryTotals(
                    transactions: analysis.activePeriodTransactions(payDay),
                  ),
                  activePlanSummary:
                      ctx
                          .read<FinancialPlanProvider>()
                          .activePlan
                          ?.toAiContextSummary(),
                );
              },
            );
          },
        ),
        Provider<ReceiptOcrService>(
          create:
              (ctx) => HybridOcrService(
                gateway: GatewayOcrService(
                  baseUrl: AiGatewayConfig.baseUrl,
                  appToken: AiGatewayConfig.appToken,
                  deviceIdProvider: identity.getOrCreate,
                  timeout: AiGatewayConfig.timeout,
                  getByokConfig: () => byokProvider.config,
                  onQuotaUpdated:
                      (quota) => unawaited(
                        ctx.read<SettingsProvider>().recordOcrQuota(quota),
                      ),
                ),
                local: LocalOcrService(),
                isOfflineOnly:
                    () => ctx.read<SettingsProvider>().ocrOfflineOnly,
              ),
        ),
        ChangeNotifierProvider(
          create: (_) => WidgetProvider(hiveService: hs)..initialSync(),
        ),
        Provider<BackupRestoreService>(
          create: (_) => BackupRestoreService(hiveService: hs),
        ),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Monera',
        theme: AppTheme.lightTheme,
        themeMode: ThemeMode.light,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
        locale: const Locale('id', 'ID'),
        home: Builder(
          builder: (context) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                final sp = Provider.of<SettingsProvider>(
                  context,
                  listen: false,
                );
                sp.rescheduleAll();
              }
            });
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(minScaleFactor: 1.0, maxScaleFactor: 2.0),
              ),
              child:
                  widget.isFirstTime
                      ? OnboardingScreen(
                        showPlannerAfterOnboarding: widget.showInitialPlanner,
                      )
                      : widget.showInitialPlanner
                      ? const FinancialPlannerWizardScreen(
                        isOnboardingFlow: true,
                      )
                      : const MainScreen(),
            );
          },
        ),
      ),
    );
  }
}
