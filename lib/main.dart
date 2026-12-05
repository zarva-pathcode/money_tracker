import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';
import 'providers/analysis_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/plan_provider.dart';
import 'providers/budget_provider.dart';
import 'features/shell/screens/main_screen.dart';
import 'features/settings/screens/onboarding_screen.dart';
import 'services/backup_restore_service.dart';
import 'services/hive_service.dart';
import 'services/savings_service.dart';
import 'services/notification_service.dart';
import 'providers/settings_provider.dart';
import 'providers/widget_provider.dart';
import 'package:home_widget/home_widget.dart';
import 'features/transaction/screens/add_expense_screen.dart';
import 'services/dictionary_service.dart';
import 'utils/deep_link_router.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
Uri? pendingWidgetUri;
void Function()? onWidgetVoiceTrigger;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final hiveService = HiveService();
  await hiveService.init();
  await NotificationService.init();
  await NotificationService.requestAndCheckPermission();
  await initializeDateFormatting('id_ID', null);
  DictionaryService.instance.setHiveService(hiveService);
  await DictionaryService.instance.init();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final bool isFirstTime = hiveService.isFirstTime();

  runApp(MyApp(isFirstTime: isFirstTime, hiveService: hiveService));
}

class MyApp extends StatefulWidget {
  final bool isFirstTime;
  final HiveService hiveService;

  const MyApp({
    super.key,
    required this.isFirstTime,
    required this.hiveService,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    _setupHomeWidget();
  }

  void _setupHomeWidget() {
    HomeWidget.widgetClicked.listen(_handleWidgetClick);
    HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetClick);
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
    return MultiProvider(
      providers: [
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
        title: 'Expense Tracker',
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
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.noScaling),
              child:
                  widget.isFirstTime
                      ? const OnboardingScreen()
                      : const MainScreen(),
            );
          },
        ),
      ),
    );
  }
}
