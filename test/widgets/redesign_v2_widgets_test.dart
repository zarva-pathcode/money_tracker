import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/features/home/screens/home_screen.dart';
import 'package:money_tracker/features/home/widgets/home_hero_card.dart';
import 'package:money_tracker/features/home/widgets/today_budget_card.dart';
import 'package:money_tracker/features/plan/widgets/add_budget_bottom_sheet.dart';
import 'package:money_tracker/features/report/widgets/category_breakdown_list.dart';
import 'package:money_tracker/features/report/widgets/income_category_breakdown.dart';
import 'package:money_tracker/features/report/widgets/monthly_donut_card.dart';
import 'package:money_tracker/features/report/widgets/monthly_spline_card.dart';
import 'package:money_tracker/features/report/widgets/report_stat_grid.dart';
import 'package:money_tracker/features/shell/widgets/add_transaction_sheet.dart';
import 'package:money_tracker/features/shell/widgets/main_bottom_nav.dart';
import 'package:money_tracker/features/shell/widgets/voice_fab.dart';
import 'package:money_tracker/features/transaction/widgets/amount_hero_input.dart';
import 'package:money_tracker/features/transaction/widgets/category_picker.dart';
import 'package:money_tracker/features/transaction/widgets/numeric_keyboard.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/chart_data.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/filter_bottom_sheet.dart';
import 'package:money_tracker/shared/widgets/month_filter_selector.dart';
import 'package:money_tracker/shared/widgets/overspend_bottom_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_hive_service.dart';

Widget _wrap(Widget child, {Size size = const Size(390, 844)}) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('Chaos Test — Redesign v2 Data-Viz & Shell Widgets', () {
    testWidgets(
      'BudgetArcGauge, RadialGoalRing & PacingProgressBar tahan nilai NaN/negatif/infinity',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BudgetArcGauge(
                  progress: double.nan,
                  pacingProgress: double.infinity,
                  centerValue: 'Rp 0',
                  centerSubtitle: 'sisa 0 hr',
                ),
                SizedBox(height: 12),
                RadialGoalRing(
                  progress: -0.5,
                  color: AppTheme.electricCobalt,
                  label: '0%',
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: 240,
                  child: PacingProgressBar(
                    progress: 2.5,
                    pacingProgress: double.nan,
                    color: AppTheme.electricCobalt,
                  ),
                ),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Rp 0'), findsOneWidget);
        expect(find.text('0%'), findsOneWidget);
      },
    );

    testWidgets(
      'SegmentedSplitBar aman saat menerima list kosong atau semua segmen <= 0 / NaN',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedSplitBar(segments: []),
                  SizedBox(height: 12),
                  SegmentedSplitBar(
                    segments: [
                      SplitSegment(
                        value: 0,
                        color: AppTheme.electricCobalt,
                        label: 'A',
                      ),
                      SplitSegment(
                        value: -100,
                        color: AppTheme.deepInk,
                        label: 'B',
                      ),
                      SplitSegment(
                        value: double.nan,
                        color: AppTheme.skyAccent,
                        label: 'C',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VoiceFab menangani tap cepat serta long-press + geser atas untuk batal',
      (tester) async {
        var tapped = false;
        var started = false;
        bool? cancelledResult;
        var sawCancelling = false;

        await tester.pumpWidget(
          _wrap(
            VoiceFab(
              isRecording: false,
              onTap: () => tapped = true,
              onRecordStart: () => started = true,
              onRecordEnd: (c) => cancelledResult = c,
              onCancelStateChanged: (_, cancelling) {
                if (cancelling) sawCancelling = true;
              },
            ),
          ),
        );

        await tester.tap(find.byType(VoiceFab));
        await tester.pumpAndSettle();
        expect(tapped, isTrue);
        expect(find.byIcon(Icons.mic_rounded), findsNothing);

        final center = tester.getCenter(find.byType(VoiceFab));
        final gesture = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 600));
        expect(started, isTrue);

        await gesture.moveBy(const Offset(0, -100));
        await tester.pump();
        expect(sawCancelling, isTrue);

        await gesture.up();
        await tester.pump();
        expect(cancelledResult, isTrue);
      },
    );

    testWidgets(
      'MainBottomNav merender 4 tab, animasi isSelected aman saat ganti tab di layar sempit 320px',
      (tester) async {
        var currentIndex = 0;
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                return MainBottomNav(
                  currentIndex: currentIndex,
                  onItemSelected: (idx) => setState(() => currentIndex = idx),
                );
              },
            ),
            size: const Size(320, 640),
          ),
        );

        expect(tester.takeException(), isNull);
        for (final entry in <(String, int)>[
          ('Statistik', 1),
          ('Rencana', 2),
          ('Pengaturan', 3),
          ('Beranda', 0),
        ]) {
          await tester.tap(find.bySemanticsLabel(entry.$1));
          await tester.pumpAndSettle();
          expect(currentIndex, entry.$2);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'MonthlySplineCard aman pada 0 transaksi dan mengecualikan kategori Tabungan',
      (tester) async {
        final emptyBuckets = MonthlySplineCard.bucketWeeklyExpenses(const []);
        expect(emptyBuckets.length, 5);
        expect(emptyBuckets.every((b) => b.amount == 0), isTrue);

        final mixed = [
          Expense(
            id: '1',
            title: 'Setor',
            amount: 500000,
            date: DateTime(2026, 11, 2),
            category: 'Tabungan',
            type: 'expense',
          ),
          Expense(
            id: '2',
            title: 'Kopi',
            amount: 25000,
            date: DateTime(2026, 11, 16),
            category: 'Makanan',
            type: 'expense',
          ),
        ];
        final buckets = MonthlySplineCard.bucketWeeklyExpenses(mixed);
        expect(buckets[0].amount, 0);
        expect(buckets[2].amount, 25000);

        await tester.pumpWidget(
          _wrap(
            const MonthlySplineCard(netFlow: 0, expenseTotal: 0, expenses: []),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Belum ada arus kas di periode ini'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeHeroCard tahan nominal kuadriliun di 320px, toggle visibility & tombol filter bekerja',
      (tester) async {
        final hive = FakeHiveService();
        await hive.addExpense(
          Expense(
            id: 'big1',
            title: 'Gaji Besar',
            amount: 999999999999999,
            date: DateTime.now(),
            category: 'Gaji',
            type: 'income',
          ),
        );
        final expenseProvider = ExpenseProvider(hiveService: hive);
        final analysisProvider = AnalysisProvider(
          expenseProvider: expenseProvider,
        );
        final planProvider = PlanProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        var filterTapped = false;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: analysisProvider),
              ChangeNotifierProvider.value(value: planProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
            ],
            child: _wrap(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: HomeHeroCard(
                  showKekayaanMode: false,
                  onModeChanged: (_) {},
                  hasActiveFilter: true,
                  onFilterTap: () => filterTapped = true,
                ),
              ),
              size: const Size(320, 844),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('home_visibility_toggle')), findsOneWidget);
        expect(find.byKey(const Key('home_filter_toggle')), findsOneWidget);

        await tester.tap(find.byKey(const Key('home_filter_toggle')));
        await tester.pump();
        expect(filterTapped, isTrue);

        await tester.tap(find.byKey(const Key('home_visibility_toggle')));
        await tester.pumpAndSettle();
        expect(settingsProvider.hideAmount, isTrue);
        expect(find.text('Rp •••••'), findsOneWidget);
      },
    );

    testWidgets(
      'AmountHeroInput tahan nominal panjang tanpa overflow di layar 320px',
      (tester) async {
        final controller = TextEditingController(text: '999.999.999.999.999');
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: AmountHeroInput(
                controller: controller,
                transactionType: 'expense',
                onTapAmount: () {},
                onClear: () {},
                onQuickAdd: (_) {},
              ),
            ),
            size: const Size(320, 640),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Rp 999.999.999.999.999'), findsOneWidget);
      },
    );

    testWidgets(
      'ReportStatGrid aman merender nilai nol dan angka besar di layar 320px',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: ReportStatGrid(
                avgExpense: 0,
                avgIncome: 999999999999,
                highestMonth: null,
                highestValue: 0,
              ),
            ),
            size: const Size(320, 844),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Rata-rata Keluar'), findsOneWidget);
        expect(find.text('Paling Boros'), findsOneWidget);
      },
    );

    testWidgets(
      'HomeScreen tidak merender MonthFilterSelector maupun search TextField dan tetap tampilkan total transaksi',
      (tester) async {
        final hive = FakeHiveService();
        await hive.addExpense(
          Expense(
            id: 'tx1',
            title: 'Kopi',
            amount: 25000,
            date: DateTime.now(),
            category: 'Makanan',
            type: 'expense',
          ),
        );
        final expenseProvider = ExpenseProvider(hiveService: hive);
        final analysisProvider = AnalysisProvider(
          expenseProvider: expenseProvider,
        );
        final planProvider = PlanProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: analysisProvider),
              ChangeNotifierProvider.value(value: planProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: MaterialApp(
              theme: ThemeData(useMaterial3: true),
              home: const MediaQuery(
                data: MediaQueryData(size: Size(390, 844)),
                child: Scaffold(body: HomeScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(MonthFilterSelector), findsNothing);
        expect(find.byType(TextField), findsNothing);
        expect(find.text('1 transaksi'), findsOneWidget);
      },
    );

    testWidgets(
      'CategoryPicker dan NumericKeyboard(showToolbar: false) tidak overflow di layar 320px',
      (tester) async {
        var selectedCategory = 'Makanan';
        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: CategoryPicker(
                          selectedCategory: selectedCategory,
                          transactionType: 'expense',
                          onCategoryChanged:
                              (c) => setState(() => selectedCategory = c),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 236,
                        child: NumericKeyboard(
                          showToolbar: false,
                          onKeyPressed: (_) {},
                          onBackspace: () {},
                          onSubmit: () {},
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            size: const Size(320, 844),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('000'), findsOneWidget);
        expect(find.text('Selesai'), findsNothing);
      },
    );

    testWidgets(
      'HomeHeroCard tombol filter rata kanan di 390px dan tombol cepat pertama berlabel Catat',
      (tester) async {
        final hive = FakeHiveService();
        final expenseProvider = ExpenseProvider(hiveService: hive);
        final analysisProvider = AnalysisProvider(
          expenseProvider: expenseProvider,
        );
        final planProvider = PlanProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        var addExpenseTapped = false;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: analysisProvider),
              ChangeNotifierProvider.value(value: planProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
            ],
            child: _wrap(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: HomeHeroCard(
                  showKekayaanMode: false,
                  onModeChanged: (_) {},
                  onFilterTap: () {},
                  onAddExpenseTap: () => addExpenseTapped = true,
                  onScanTap: () {},
                  onSavingsTap: () {},
                  onAiTap: () {},
                ),
              ),
              size: const Size(390, 844),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final filterBtn = find.byKey(const Key('home_filter_toggle'));
        expect(tester.getTopRight(filterBtn).dx, greaterThan(340));

        final addExpenseBtn = find.byKey(const Key('home_add_expense_action'));
        expect(addExpenseBtn, findsOneWidget);
        expect(find.text('Catat'), findsOneWidget);
        expect(find.text('Pengeluaran'), findsNothing);
        expect(find.text('Suara'), findsNothing);

        await tester.tap(addExpenseBtn);
        await tester.pump();
        expect(addExpenseTapped, isTrue);
      },
    );

    testWidgets(
      'HomeScreen lengkap tahan nominal ekstrem pada viewport 320px dan TextScaler 1.25 tanpa overflow',
      (tester) async {
        final hive = FakeHiveService();
        final now = DateTime.now();
        await hive.addExpense(
          Expense(
            id: 'inc1',
            title: 'Gaji Kuadriliun Sangat Panjang Sekali Namanya',
            amount: 999999999999999,
            date: now,
            category: 'Gaji',
            type: 'income',
          ),
        );
        await hive.addExpense(
          Expense(
            id: 'exp1',
            title: 'Belanja Bulanan Supermarket Besar Sekali',
            amount: 250000000,
            date: now,
            category: 'Makanan',
            type: 'expense',
          ),
        );
        await hive.addBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 3000000),
        );

        final expenseProvider = ExpenseProvider(hiveService: hive);
        final analysisProvider = AnalysisProvider(
          expenseProvider: expenseProvider,
        );
        final planProvider = PlanProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: analysisProvider),
              ChangeNotifierProvider.value(value: planProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: MaterialApp(
              theme: ThemeData(useMaterial3: true),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 844),
                  textScaler: TextScaler.linear(1.25),
                ),
                child: Scaffold(
                  body: HomeScreen(
                    onAddExpenseTap: () {},
                    onScanTap: () {},
                    onSavingsTap: () {},
                    onAiTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(TodayBudgetCard), findsOneWidget);
      },
    );

    testWidgets(
      'TodayBudgetCard tampil ringkas ala FigCraft (normal Aman, Habis, Over + hideAmount) dan tahan 320px',
      (tester) async {
        final hive = FakeHiveService();
        final now = DateTime.now();
        final yesterday = now.subtract(const Duration(days: 1));
        await hive.addBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 300000),
        );

        final expenseProvider = ExpenseProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
          now: () => now,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: _wrap(
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: TodayBudgetCard(),
              ),
              size: const Size(320, 844),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // State normal: Jatah Hari Ini · Sisa X hr + pill persentase, tanpa chevron
        expect(find.textContaining('Jatah Hari Ini · Sisa'), findsOneWidget);
        expect(find.textContaining('%'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
        expect(tester.takeException(), isNull);

        // State exhausted: habiskan jatah sebelum hari ini
        await expenseProvider.addExpense(
          Expense(
            id: 'e-prev',
            title: 'Habis Kemarin',
            amount: 300000,
            date: DateTime(yesterday.year, yesterday.month, yesterday.day, 12),
            category: 'Makanan',
            type: 'expense',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Batas periode tercapai'), findsOneWidget);
        expect(find.text('Habis'), findsOneWidget);

        // State over + hideAmount: transaksi hari ini melebihi jatah nol + privasi aktif
        await expenseProvider.addExpense(
          Expense(
            id: 'e-today',
            title: 'Kopi',
            amount: 25000,
            date: now,
            category: 'Makanan',
            type: 'expense',
          ),
        );
        await settingsProvider.setHideAmount(true);
        await tester.pumpAndSettle();

        expect(find.text('Over'), findsOneWidget);
        expect(find.textContaining('Rp •••'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AppGlassSheet & BreakdownBottomSheet tahan over-budget, Utuh, Atur callback dan 320px tanpa overflow',
      (tester) async {
        final hive = FakeHiveService();
        final now = DateTime.now();
        await hive.addBudget(
          BudgetItem(id: 'b-food', category: 'Makanan', limitAmount: 300000),
        );
        await hive.addBudget(
          BudgetItem(
            id: 'b-trans',
            category: 'Transportasi',
            limitAmount: 300000,
          ),
        );
        await hive.addExpense(
          Expense(
            id: 'e-over',
            title: 'Traktir',
            amount: 500000,
            date: now,
            category: 'Makanan',
            type: 'expense',
          ),
        );

        final expenseProvider = ExpenseProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
          now: () => now,
        );
        var manageTapped = false;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: MaterialApp(
              theme: ThemeData(useMaterial3: true),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 700),
                  textScaler: TextScaler.linear(1.25),
                ),
                child: Scaffold(
                  body: Center(
                    child: TodayBudgetCard(
                      onManageBudgetTap: () => manageTapped = true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(TodayBudgetCard));
        await tester.pumpAndSettle();

        expect(find.byType(AppGlassSheet), findsOneWidget);
        expect(find.text('Utuh'), findsOneWidget);
        expect(find.text('Atur'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Atur'));
        await tester.pumpAndSettle();
        expect(manageTapped, isTrue);
      },
    );

    testWidgets(
      'Seluruh Floating Frosted Glass Sheets (Catat, Filter, Overspend, Atur Anggaran) aman di 320px',
      (tester) async {
        final hive = FakeHiveService();
        final expenseProvider = ExpenseProvider(hiveService: hive);
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
        );
        final plans = [
          PlanItem(
            id: 'p1',
            title: 'Dana Darurat',
            targetAmount: 5000000,
            currentAmount: 2000000,
            iconCodePoint: 0xe88a,
            colorValue: 0xFF2563FF,
          ),
        ];

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: _wrap(
              Builder(
                builder:
                    (ctx) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed:
                              () => showAddTransactionSheet(
                                context: ctx,
                                onSelectExpense: () {},
                                onSelectIncome: () {},
                                onScanReceipt: () {},
                                onManageSubscription: () {},
                              ),
                          child: const Text('BukaCatat'),
                        ),
                        const FilterBottomSheet(),
                      ],
                    ),
              ),
              size: const Size(320, 844),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Terapkan Filter'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('BukaCatat'));
        await tester.pumpAndSettle();
        expect(find.text('Catat Baru'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: _wrap(
              OverspendBottomSheet(
                shortfall: 350000,
                plans: plans,
                totalPlansBalance: 2000000,
              ),
              size: const Size(320, 844),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Saldo Kas Kurang'), findsOneWidget);
        expect(find.text('Tarik & Simpan Transaksi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: _wrap(
              const AddBudgetBottomSheet(),
              size: const Size(320, 844),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Atur Anggaran'), findsOneWidget);
        expect(find.text('Simpan Anggaran'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PacingProgressBar merender lebar fill berwarna secara presisi (bukan 0px) dan aman di nilai ekstrem',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const SizedBox(
              width: 200,
              child: PacingProgressBar(
                progress: 0.5,
                pacingProgress: 0.4,
                color: AppTheme.electricCobalt,
                height: 8,
              ),
            ),
          ),
        );

        final fillFinder = find.byKey(const ValueKey('pacing_progress_fill'));
        expect(fillFinder, findsOneWidget);
        expect(tester.getSize(fillFinder), const Size(100.0, 8.0));

        // Progres sangat kecil (1%): lebar minimal sama dengan height (8px) agar tetap tampak
        await tester.pumpWidget(
          _wrap(
            const SizedBox(
              width: 200,
              child: PacingProgressBar(
                progress: 0.01,
                pacingProgress: 0.4,
                color: AppTheme.electricCobalt,
                height: 8,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(fillFinder, findsOneWidget);
        expect(tester.getSize(fillFinder), const Size(8.0, 8.0));

        // Progres 0 dan NaN: tidak merender fill bar
        for (final invalid in [0.0, double.nan]) {
          await tester.pumpWidget(
            _wrap(
              SizedBox(
                width: 200,
                child: PacingProgressBar(
                  progress: invalid,
                  pacingProgress: 0.4,
                  color: AppTheme.electricCobalt,
                  height: 8,
                ),
              ),
            ),
          );
          expect(fillFinder, findsNothing);
        }
      },
    );

    testWidgets(
      'Bottom sheet Rincian Jatah Hari Ini merender bar progres berwarna dengan lebar > 0 saat spentToday > 0',
      (tester) async {
        final hive = FakeHiveService();
        final now = DateTime.now();
        await hive.addBudget(
          BudgetItem(id: 'b1', category: 'Makanan', limitAmount: 1000000),
        );
        await hive.addExpense(
          Expense(
            id: 'e1',
            title: 'Makan Siang',
            amount: 25000,
            date: now,
            category: 'Makanan',
            type: 'expense',
          ),
        );

        final expenseProvider = ExpenseProvider(hiveService: hive);
        final settingsProvider = SettingsProvider(hiveService: hive);
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: expenseProvider),
              ChangeNotifierProvider.value(value: settingsProvider),
              ChangeNotifierProvider.value(value: budgetProvider),
            ],
            child: _wrap(const TodayBudgetCard()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(TodayBudgetCard));
        await tester.pumpAndSettle();

        final fillFinder = find.byKey(const ValueKey('pacing_progress_fill'));
        // 1 di TodayBudgetCard (belakang sheet) + 1 di _BreakdownBottomSheet
        expect(fillFinder, findsNWidgets(2));
        expect(tester.getSize(fillFinder.last).width, greaterThan(0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'MonthlySplineCard tahan data ekstrem di 320px (hanya Mg 1 atau Mg 4, nominal besar, Hemat/Naik) tanpa overflow',
      (tester) async {
        final mg1Only = [
          Expense(
            id: 'm1',
            title: 'Proyek',
            amount: 125000000,
            date: DateTime(2026, 11, 2),
            category: 'Belanja',
            type: 'expense',
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MonthlySplineCard(
                netFlow: 125000000,
                expenseTotal: 125000000,
                previousExpenseTotal: 150000000,
                expenses: mg1Only,
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Mg 1 · Rp 125jt'), findsOneWidget);
        expect(find.text('↓ 17% Hemat'), findsOneWidget);
        expect(find.textContaining('Masuk '), findsNothing);

        final mg4Only = [
          Expense(
            id: 'm4',
            title: 'Tagihan',
            amount: 9000000,
            date: DateTime(2026, 11, 27),
            category: 'Tagihan',
            type: 'expense',
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MonthlySplineCard(
                netFlow: -1000000,
                expenseTotal: 9000000,
                previousExpenseTotal: 6000000,
                expenses: mg4Only,
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Mg 4 · Rp 9jt'), findsOneWidget);
        expect(find.text('↑ 50% Naik'), findsOneWidget);

        final mg5 = MonthlySplineCard.bucketWeeklyExpenses([
          Expense(
            id: 'm5',
            title: 'Akhir Bulan',
            amount: 75000,
            date: DateTime(2026, 1, 30),
            category: 'Makanan',
            type: 'expense',
          ),
        ]);
        expect(mg5.length, 5);
        expect(mg5[4].label, 'Mg 5');
        expect(mg5[4].amount, 75000);
        expect(mg5[3].amount, 0);
      },
    );

    testWidgets(
      'MonthlySplineCard interaktif: tap label Mg 1..Mg 4 memindahkan callout pill ke minggu terpilih',
      (tester) async {
        final txs = [
          Expense(
            id: 'w1',
            title: 'Makan',
            amount: 100000,
            date: DateTime(2026, 11, 2),
            category: 'Makanan',
            type: 'expense',
          ),
          Expense(
            id: 'w3',
            title: 'Belanja',
            amount: 520000,
            date: DateTime(2026, 11, 17),
            category: 'Belanja',
            type: 'expense',
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MonthlySplineCard(
                netFlow: 4000000,
                expenseTotal: 620000,
                expenses: txs,
              ),
            ),
            size: const Size(390, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mg 3 · Rp 520rb'), findsOneWidget);

        await tester.tap(find.text('Mg 1'));
        await tester.pumpAndSettle();

        expect(find.text('Mg 1 · Rp 100rb'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'MonthlyDonutCard tombol switch 1-tap memicu perpindahan Pengeluaran <-> Pemasukan di 320px tanpa overflow',
      (tester) async {
        var isIncome = false;
        final currency = NumberFormat.currency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );

        await tester.pumpWidget(
          _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: MonthlyDonutCard(
                    isIncome: isIncome,
                    totalAmount: isIncome ? 8500000 : 1200000,
                    chartData: [
                      ChartData(
                        isIncome ? 'Gaji' : 'Makanan',
                        isIncome ? 8500000 : 1200000,
                        AppTheme.electricCobalt,
                      ),
                    ],
                    periodLabel: 'November 2026',
                    topCategory: isIncome ? 'Gaji' : 'Makanan',
                    topCategoryAmount: isIncome ? 8500000 : 1200000,
                    topPercent: 1.0,
                    currency: currency,
                    onToggleMode: () => setState(() => isIncome = !isIncome),
                  ),
                );
              },
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kategori Pengeluaran'), findsOneWidget);
        expect(find.text('Pengeluaran'), findsOneWidget);

        await tester.tap(find.text('Pengeluaran'));
        await tester.pumpAndSettle();

        expect(find.text('Kategori Pemasukan'), findsOneWidget);
        expect(find.text('Pemasukan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ExpenseCategoryBreakdown Varian C: 1 GlassCard, depth bar proporsional, state Over & drill-down aman di 320px',
      (tester) async {
        final txs = [
          for (int i = 0; i < 4; i++)
            Expense(
              id: 'l$i',
              title: 'Lainnya $i',
              amount: 53750,
              date: DateTime(2026, 11, 10 + i),
              category: 'Lainnya',
              type: 'expense',
            ),
          Expense(
            id: 'm1',
            title: 'Makan Siang',
            amount: 690000,
            date: DateTime(2026, 11, 15),
            category: 'Makanan',
            type: 'expense',
          ),
          Expense(
            id: 't1',
            title: 'Listrik',
            amount: 430000,
            date: DateTime(2026, 11, 16),
            category: 'Tagihan',
            type: 'expense',
          ),
          Expense(
            id: 'tr1',
            title: 'Bensin',
            amount: 315000,
            date: DateTime(2026, 11, 17),
            category: 'Transportasi',
            type: 'expense',
          ),
        ];

        final budgets = [
          BudgetItem(id: 'bm', category: 'Makanan', limitAmount: 1000000),
          BudgetItem(id: 'bt', category: 'Tagihan', limitAmount: 500000),
          BudgetItem(id: 'btr', category: 'Transportasi', limitAmount: 300000),
        ];

        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ExpenseCategoryBreakdown(
                totals: const {
                  'Makanan': 690000,
                  'Tagihan': 430000,
                  'Transportasi': 315000,
                  'Lainnya': 215000,
                },
                transactions: txs,
                grandTotal: 1650000,
                budgets: budgets,
                periodLabel: 'November 2026',
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Batas Rp 1jt'), findsOneWidget);
        expect(find.text('Batas Rp 500rb'), findsOneWidget);
        expect(find.text('Over +Rp 15rb'), findsOneWidget);
        expect(find.text('105%'), findsOneWidget);
        expect(find.text('4 transaksi'), findsOneWidget);

        final fills = tester.widgetList<DecoratedBox>(
          find.byKey(const ValueKey('category_depth_fill')),
        );
        expect(fills.length, 4);
        for (final box
            in find.byKey(const ValueKey('category_depth_fill')).evaluate()) {
          expect(box.size?.width, greaterThan(0));
        }

        // Tap baris untuk memastikan drill-down bottom sheet terbuka
        await tester.tap(find.byKey(const ValueKey('Makanan')));
        await tester.pumpAndSettle();
        expect(find.text('Makan Siang'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ExpenseCategoryBreakdown tahan nilai ekstrem (limitAmount 0, grandTotal 0, NaN) dan empty state',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ExpenseCategoryBreakdown(
                totals: const {'Makanan': double.nan, 'Belanja': 999999999},
                transactions: const [],
                grandTotal: 0,
                budgets: [
                  BudgetItem(id: 'bm0', category: 'Makanan', limitAmount: 0),
                ],
                periodLabel: 'November 2026',
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.textContaining('Infinity'), findsNothing);
        expect(find.textContaining('NaN'), findsNothing);

        await tester.pumpWidget(
          _wrap(
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: ExpenseCategoryBreakdown(
                totals: {},
                transactions: [],
                grandTotal: 0,
                budgets: [],
                periodLabel: 'November 2026',
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum ada pengeluaran bulan ini'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'IncomeCategoryBreakdown Varian C aman di 320px + empty state',
      (tester) async {
        final txs = [
          Expense(
            id: 'g1',
            title: 'Gaji Bulanan',
            amount: 8500000,
            date: DateTime(2026, 11, 25),
            category: 'Gaji',
            type: 'income',
          ),
          Expense(
            id: 'b1',
            title: 'Bonus Proyek',
            amount: 1500000,
            date: DateTime(2026, 11, 26),
            category: 'Bonus',
            type: 'income',
          ),
        ];

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: IncomeCategoryBreakdown(
                totals: const {'Gaji': 8500000, 'Bonus': 1500000},
                transactions: txs,
                grandTotal: 10000000,
                periodLabel: 'November 2026',
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Gaji'), findsOneWidget);
        expect(find.text('85%'), findsOneWidget);
        expect(find.text('1 transaksi'), findsNWidgets(2));
        expect(
          find.byKey(const ValueKey('category_depth_fill')),
          findsNWidgets(2),
        );

        await tester.pumpWidget(
          _wrap(
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: IncomeCategoryBreakdown(
                totals: {},
                transactions: [],
                grandTotal: 0,
                periodLabel: 'November 2026',
              ),
            ),
            size: const Size(320, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum ada pemasukan bulan ini'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
