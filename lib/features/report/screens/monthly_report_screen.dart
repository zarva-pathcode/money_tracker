import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/models/chart_data.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/shared/widgets/month_picker_button.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/features/planner/screens/financial_plan_result_screen.dart';
import 'package:money_tracker/features/planner/screens/financial_planner_wizard_screen.dart';
import 'package:money_tracker/features/planner/widgets/planner_entry_card.dart';
import 'package:money_tracker/utils/period_helper.dart';
import '../widgets/category_breakdown_list.dart';
import '../widgets/category_detail_bottom_sheet.dart';
import '../widgets/income_category_breakdown.dart';
import '../widgets/monthly_cashflow_list.dart';
import '../widgets/monthly_donut_card.dart';
import '../widgets/monthly_spline_card.dart';
import '../widgets/report_ai_entry_card.dart';
import '../widgets/report_stat_grid.dart';
import '../widgets/wealth_summary_card.dart';
import '../widgets/yearly_charts.dart';
import '../widgets/yoy_comparison_card.dart';

class MonthlyReportScreen extends StatefulWidget {
  final VoidCallback? onAiTap;
  final bool isActive;

  const MonthlyReportScreen({super.key, this.onAiTap, this.isActive = true});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _showIncome = false;
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final analysisProvider = context.read<AnalysisProvider>();
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final planProvider = Provider.of<PlanProvider>(context);
    final payDay = context.select<SettingsProvider, int>(
      (settings) => settings.periodStartDay,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              backgroundColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              floating: true,
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: Row(
                children: [
                  const Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Statistik',
                        maxLines: 1,
                        style: TextStyle(
                          color: AppTheme.deepInk,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        indicator: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.deepInk.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        labelColor: AppTheme.deepInk,
                        unselectedLabelColor: AppTheme.slateText,
                        labelPadding: EdgeInsets.zero,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                        tabs: const [
                          Tab(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Bulanan', maxLines: 1),
                            ),
                          ),
                          Tab(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Tahunan', maxLines: 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: FadeThroughSwitcher(
                        duration: AppMotion.fast,
                        child:
                            _tabController.index == 0
                                ? MonthPickerButton(
                                  key: const ValueKey('report_month_picker'),
                                  selectedMonth:
                                      expenseProvider.selectedMonthFilter,
                                  selectedYear: expenseProvider.selectedYear,
                                  onMonthChanged:
                                      (month, year) => expenseProvider
                                          .setMonthFilter(month, year: year),
                                )
                                : _YearPillButton(
                                  key: const ValueKey('report_year_picker'),
                                  year: _selectedYear,
                                  onTap: () => _showYearPickerSheet(context),
                                ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildMonthlyTab(
              context,
              expenseProvider,
              analysisProvider,
              budgetProvider,
              planProvider,
              payDay,
            ),
            _buildYearlyTab(
              context,
              expenseProvider,
              analysisProvider,
              planProvider,
            ),
          ],
        ),
      ),
    );
  }

  FinancialPlanProvider? _safeReadPlanner(
    BuildContext context, {
    bool listen = true,
  }) {
    try {
      return Provider.of<FinancialPlanProvider>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _showYearPickerSheet(BuildContext context) {
    final nowYear = DateTime.now().year;
    final years = List.generate(nowYear - 2020 + 1, (i) => nowYear - i);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder:
          (ctx) => AppGlassSheet(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppGlassSheet.headerRow(
                  title: const Text(
                    'Pilih Tahun Laporan',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.deepInk,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children:
                      years.map((y) {
                        final selected = y == _selectedYear;
                        return InkWell(
                          onTap: () {
                            setState(() => _selectedYear = y);
                            Navigator.pop(ctx);
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  selected
                                      ? AppTheme.deepInk
                                      : Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    selected
                                        ? AppTheme.deepInk
                                        : AppTheme.white,
                              ),
                            ),
                            child: Text(
                              '$y',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color:
                                    selected
                                        ? AppTheme.white
                                        : AppTheme.deepInk,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildMonthlyTab(
    BuildContext context,
    ExpenseProvider expenseProvider,
    AnalysisProvider analysisProvider,
    BudgetProvider budgetProvider,
    PlanProvider planProvider,
    int payDay,
  ) {
    final isIncome = _showIncome;
    final periodExpenses = analysisProvider.periodExpensesForSelection(payDay);
    final chartData =
        isIncome
            ? _prepareIncomeChartData(analysisProvider, periodExpenses)
            : _prepareChartData(analysisProvider, periodExpenses);
    final incomeTotal = analysisProvider.operationalIncome(periodExpenses);
    final expenseTotal = analysisProvider.operationalExpense(periodExpenses);
    final totalAmount = isIncome ? incomeTotal : expenseTotal;
    final netFlow = incomeTotal - expenseTotal;
    final periodLabel = analysisProvider.periodLabelForSelection(payDay);
    final selectedMonth =
        expenseProvider.selectedMonthFilter == MonthFilter.all
            ? DateTime.now().month
            : expenseProvider.selectedMonthFilter.index + 1;
    final periodStart = PeriodHelper.getPeriodStartForMonth(
      payDay,
      expenseProvider.selectedYear,
      selectedMonth,
    );

    final highlightTotals =
        isIncome
            ? analysisProvider.getIncomeCategoryTotals(
              transactions: periodExpenses,
            )
            : analysisProvider.getCategoryTotals(transactions: periodExpenses);
    String? topCategory;
    double topCategoryAmount = 0;
    highlightTotals.forEach((name, amount) {
      if (amount > topCategoryAmount) {
        topCategoryAmount = amount;
        topCategory = name;
      }
    });
    final topPercent = totalAmount > 0 ? topCategoryAmount / totalAmount : 0.0;

    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final allTimeBal = analysisProvider.allTimeBalance;
    final totalGoals = planProvider.plans.fold<double>(
      0,
      (sum, p) => sum + p.currentAmount,
    );

    final prevExpense = analysisProvider.getPreviousPeriodOperationalExpenses(
      payDay: payDay,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 116),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StaggeredEntrance(
 active: widget.isActive,
            index: 0,
            child: FadeThroughSwitcher(
              duration: AppMotion.fast,
              alignment: Alignment.topCenter,
              child: MonthlySplineCard(
                key: ValueKey(
                  'spline_${expenseProvider.selectedYear}_${expenseProvider.selectedMonthFilter.name}',
                ),
                netFlow: netFlow,
                expenseTotal: expenseTotal,
                previousExpenseTotal: prevExpense,
                periodStart: periodStart,
                expenses: periodExpenses,
              ),
            ),
          ),
          const SizedBox(height: 16),
          StaggeredEntrance(
 active: widget.isActive,
            index: 1,
            child: MonthlyDonutCard(
              isIncome: isIncome,
              totalAmount: totalAmount,
              chartData: chartData,
              periodLabel: periodLabel,
              topCategory: topCategory,
              topCategoryAmount: topCategoryAmount,
              topPercent: topPercent,
              currency: currency,
              onToggleMode: () => setState(() => _showIncome = !_showIncome),
              onTopCategoryTap:
                  topCategory == null
                      ? null
                      : () {
                        final cat = topCategory!;
                        final typeStr = isIncome ? 'income' : 'expense';
                        final catTxs =
                            periodExpenses
                                .where(
                                  (e) =>
                                      e.category == cat && e.type == typeStr,
                                )
                                .toList()
                              ..sort((a, b) => b.date.compareTo(a.date));
                        BudgetItem? matchedBudget;
                        for (final b in budgetProvider.budgets) {
                          if (b.category == cat) {
                            matchedBudget = b;
                            break;
                          }
                        }
                        CategoryDetailBottomSheet.show(
                          context,
                          categoryName: cat,
                          transactions: catTxs,
                          type: typeStr,
                          periodLabel: periodLabel,
                          categoryTotal: topCategoryAmount,
                          grandTotal: totalAmount,
                          budgetLimit:
                              isIncome ? null : matchedBudget?.limitAmount,
                        );
                      },
            ),
          ),
          const SizedBox(height: 16),
          WealthSummaryCard(allTimeBalance: allTimeBal, totalGoals: totalGoals),
          if (_safeReadPlanner(context) case final planner?) ...[
            const SizedBox(height: 16),
            PlannerEntryCard(
              activePlan: planner.activePlan,
              onTap: () {
                final active = planner.activePlan;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder:
                        (_) =>
                            active != null
                                ? FinancialPlanResultScreen(
                                  profile: active,
                                  onRecalculate: () {
                                    Navigator.of(context).pop();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder:
                                            (_) =>
                                                const FinancialPlannerWizardScreen(),
                                      ),
                                    );
                                  },
                                )
                                : const FinancialPlannerWizardScreen(),
                  ),
                );
              },
            ),
          ],
          if (widget.onAiTap != null) ...[
            const SizedBox(height: 16),
            ReportAiEntryCard(onTap: widget.onAiTap!),
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Rincian Kategori',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${highlightTotals.length} kategori',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FadeThroughSwitcher(
            duration: AppMotion.fast,
            alignment: Alignment.topCenter,
            child: KeyedSubtree(
              key: ValueKey(
                'breakdown_${isIncome}_${expenseProvider.selectedYear}_${expenseProvider.selectedMonthFilter.name}',
              ),
              child:
                  isIncome
                      ? IncomeCategoryBreakdown(
                        totals: highlightTotals,
                        transactions: periodExpenses,
                        grandTotal: incomeTotal,
                        periodLabel: periodLabel,
                      )
                      : ExpenseCategoryBreakdown(
                        totals: highlightTotals,
                        transactions: periodExpenses,
                        grandTotal: expenseTotal,
                        budgets: budgetProvider.budgets,
                        periodLabel: periodLabel,
                      ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearlyTab(
    BuildContext context,
    ExpenseProvider expenseProvider,
    AnalysisProvider analysisProvider,
    PlanProvider planProvider,
  ) {
    final year = _selectedYear;
    final prevYear = year - 1;
    final monthlyExpenses = analysisProvider.getMonthlyExpenseTotals(year);
    final monthlyIncomes = analysisProvider.getMonthlyIncomeTotals(year);
    final prevExpenses = analysisProvider.getMonthlyExpenseTotals(prevYear);
    final prevIncomes = analysisProvider.getMonthlyIncomeTotals(prevYear);

    final chartData =
        monthlyExpenses.entries.map((e) {
          return YearlyChartData(
            month: Constants.months[e.key - 1].substring(0, 3),
            expense: e.value,
            income: monthlyIncomes[e.key] ?? 0,
            monthIndex: e.key,
          );
        }).toList();

    final monthsSoFar = year < DateTime.now().year ? 12 : DateTime.now().month;
    final totalExpenseYear = monthlyExpenses.values.fold(
      0.0,
      (sum, v) => sum + v,
    );
    final totalIncomeYear = monthlyIncomes.values.fold(
      0.0,
      (sum, v) => sum + v,
    );
    final averageMonthlyExpense =
        monthsSoFar > 0 ? totalExpenseYear / monthsSoFar : 0.0;
    final averageMonthlyIncome =
        monthsSoFar > 0 ? totalIncomeYear / monthsSoFar : 0.0;

    final activeExpenseMonths =
        monthlyExpenses.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final highestMonth =
        activeExpenseMonths.isNotEmpty ? activeExpenseMonths.first : null;

    final prevTotalExpense = prevExpenses.values.fold(0.0, (sum, v) => sum + v);
    final prevTotalIncome = prevIncomes.values.fold(0.0, (sum, v) => sum + v);
    final expenseChange =
        prevTotalExpense > 0
            ? ((totalExpenseYear - prevTotalExpense) / prevTotalExpense * 100)
            : 0.0;
    final incomeChange =
        prevTotalIncome > 0
            ? ((totalIncomeYear - prevTotalIncome) / prevTotalIncome * 100)
            : 0.0;

    final allTimeBal = analysisProvider.allTimeBalance;
    final totalGoals = planProvider.plans.fold<double>(
      0,
      (sum, p) => sum + p.currentAmount,
    );
    final yearlyNetSaving = analysisProvider.yearlyNetSaving(year);

    final yearlyCards = <Widget>[
      if (year < DateTime.now().year)
        YoyComparisonCard(
          expenseChange: expenseChange,
          incomeChange: incomeChange,
          compareYear: prevYear,
        ),
      YearlyBarChart(data: chartData),
      CashFlowChart(data: chartData),
      ReportStatGrid(
        avgExpense: averageMonthlyExpense,
        avgIncome: averageMonthlyIncome,
        highestMonth: highestMonth?.key,
        highestValue: highestMonth?.value ?? 0,
      ),
      WealthSummaryCard(allTimeBalance: allTimeBal, totalGoals: totalGoals),
      MonthlyCashflowList(
        monthlyExpenses: monthlyExpenses,
        monthlyIncomes: monthlyIncomes,
        allExpenses: expenseProvider.allExpenses,
        year: year,
      ),
      GoalsSummaryCard(plans: planProvider.plans, netSaving: yearlyNetSaving),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 116),
      physics: const BouncingScrollPhysics(),
      child: FadeThroughSwitcher(
        duration: AppMotion.fast,
        alignment: Alignment.topCenter,
        child: Column(
          key: ValueKey('yearly_report_$year'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (var i = 0; i < yearlyCards.length; i++) ...[
              if (i > 0) SizedBox(height: i >= yearlyCards.length - 2 ? 20 : 16),
              StaggeredEntrance(
 active: widget.isActive,index: i, child: yearlyCards[i]),
            ],
          ],
        ),
      ),
    );
  }

  List<ChartData> _prepareChartData(
    AnalysisProvider provider,
    List<Expense> transactions,
  ) {
    final categoryData = provider.getCategoryDataForChart(
      transactions: transactions,
    );
    final chartData = <ChartData>[];

    categoryData.forEach((category, amount) {
      if (amount > 0) {
        final color = Constants.getCategoryStyle(category).color;
        chartData.add(ChartData(category, amount, color));
      }
    });

    if (chartData.isEmpty) {
      chartData.add(ChartData('Tidak ada data', 1.0, AppTheme.trackNeutral));
    }
    return chartData;
  }

  List<ChartData> _prepareIncomeChartData(
    AnalysisProvider provider,
    List<Expense> transactions,
  ) {
    final categoryData = provider.getIncomeCategoryDataForChart(
      transactions: transactions,
    );
    final chartData = <ChartData>[];

    categoryData.forEach((category, amount) {
      if (amount > 0) {
        final color = Constants.getCategoryStyle(category).color;
        chartData.add(ChartData(category, amount, color));
      }
    });

    if (chartData.isEmpty) {
      chartData.add(ChartData('Tidak ada data', 1.0, AppTheme.trackNeutral));
    }
    return chartData;
  }
}

class _YearPillButton extends StatelessWidget {
  final int year;
  final VoidCallback onTap;

  const _YearPillButton({super.key, required this.year, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        borderRadius: 18,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$year',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.deepInk,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: AppTheme.slateText,
            ),
          ],
        ),
      ),
    );
  }
}
