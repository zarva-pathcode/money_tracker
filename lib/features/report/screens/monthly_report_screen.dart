import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/models/chart_data.dart';
import 'package:money_tracker/utils/constants.dart';

import 'package:money_tracker/shared/widgets/month_picker_button.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/pdf_export_service.dart';
import '../widgets/cash_flow_hero.dart';
import '../widgets/category_breakdown_list.dart';
import '../widgets/income_category_breakdown.dart';
import '../widgets/monthly_cashflow_list.dart';
import '../widgets/monthly_donut_card.dart';
import '../widgets/report_mode_segment.dart';
import '../widgets/report_stat_grid.dart';
import '../widgets/report_year_picker.dart';
import '../widgets/wealth_summary_card.dart';
import '../widgets/yearly_charts.dart';
import '../widgets/yoy_comparison_card.dart';

class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  bool _showIncome = false;
  int _selectedYear = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final analysisProvider =
        context.read<AnalysisProvider>();
    final budgetProvider = Provider.of<BudgetProvider>(context);
    final planProvider = Provider.of<PlanProvider>(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                systemOverlayStyle: SystemUiOverlayStyle.dark,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                elevation: 0,
                pinned: true,
                floating: true,
                automaticallyImplyLeading: false,
                title: const Text(
                  "Statistik",
                  style: TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.black87),
                    tooltip: 'Export PDF',
                    onPressed: () => _exportPdf(context),
                  ),
                ],
                bottom: TabBar(
                  labelColor: Theme.of(context).primaryColor,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Theme.of(context).primaryColor,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  tabs: const [
                    Tab(text: "Bulanan"),
                    Tab(text: "Tahunan"),
                  ],
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              _buildMonthlyTab(context, expenseProvider, analysisProvider, budgetProvider),
              _buildYearlyTab(context, expenseProvider, analysisProvider, planProvider),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // TAB 1: BULANAN (Analisis Mendalam)
  // ==========================================
  Widget _buildMonthlyTab(
    BuildContext context,
    ExpenseProvider expenseProvider,
    AnalysisProvider analysisProvider,
    BudgetProvider budgetProvider,
  ) {
    final isIncome = _showIncome;
    final chartData = isIncome
        ? _prepareIncomeChartData(analysisProvider)
        : _prepareChartData(analysisProvider);
    final totalAmount =
        isIncome ? analysisProvider.filteredIncome : expenseProvider.totalExpenses;

    final incomeTotal = analysisProvider.filteredIncome;
    final expenseTotal = expenseProvider.totalExpenses;
    final netFlow = incomeTotal - expenseTotal;
    final periodLabel = analysisProvider.currentMonthYear;

    // Kategori terbesar untuk highlight di bawah chart.
    final highlightTotals = isIncome
        ? analysisProvider.getIncomeCategoryTotals()
        : analysisProvider.getCategoryTotals();
    String? topCategory;
    double topCategoryAmount = 0;
    highlightTotals.forEach((name, amount) {
      if (amount > topCategoryAmount) {
        topCategoryAmount = amount;
        topCategory = name;
      }
    });
    final topPercent =
        totalAmount > 0 ? topCategoryAmount / totalAmount : 0.0;

    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header + pemilih bulan
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Analisis Bulanan",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      periodLabel,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              MonthPickerButton(
                selectedMonth: expenseProvider.selectedMonthFilter,
                onMonthChanged: (month) => expenseProvider.setMonthFilter(month),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 2. Segmented switcher Pengeluaran / Pemasukan
          ReportModeSegment(
            isIncome: isIncome,
            onChanged: (value) => setState(() => _showIncome = value),
          ),
          const SizedBox(height: 16),
          // 3. Kartu hero arus kas bulanan
          CashFlowHero(
            incomeTotal: incomeTotal,
            expenseTotal: expenseTotal,
            netFlow: netFlow,
            currency: currency,
          )
              .animate()
              .fadeIn(duration: 400.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.1,
                end: 0,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),
          const SizedBox(height: 16),
          // 4. Kartu donut + highlight kategori terbesar
          MonthlyDonutCard(
            isIncome: isIncome,
            totalAmount: totalAmount,
            chartData: chartData,
            periodLabel: periodLabel,
            topCategory: topCategory,
            topCategoryAmount: topCategoryAmount,
            topPercent: topPercent,
            currency: currency,
          )
              .animate()
              .fadeIn(
                delay: 100.ms,
                duration: 400.ms,
                curve: Curves.easeOut,
              )
              .slideY(
                begin: 0.1,
                end: 0,
                delay: 100.ms,
                duration: 400.ms,
                curve: Curves.easeOutQuad,
              ),
          const SizedBox(height: 20),
          // 5. Judul rincian kategori
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Rincian Kategori",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              Text(
                "${highlightTotals.length} kategori",
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 12),
          isIncome
              ? IncomeCategoryBreakdown(
                  totals: highlightTotals,
                  transactions: expenseProvider.expenses,
                  grandTotal: incomeTotal,
                  periodLabel: periodLabel,
                )
              : ExpenseCategoryBreakdown(
                  totals: highlightTotals,
                  transactions: expenseProvider.expenses,
                  grandTotal: expenseTotal,
                  budgets: budgetProvider.budgets,
                  periodLabel: periodLabel,
                ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context) async {
    try {
      final expenseProvider = context.read<ExpenseProvider>();
      final planProvider = context.read<PlanProvider>();
      final settingsProvider = context.read<SettingsProvider>();
      final monthFilter = expenseProvider.selectedMonthFilter;
      final isAll = monthFilter == MonthFilter.all;
      final monthIndex = isAll ? 0 : monthFilter.index + 1;
      final monthExpenses = !isAll
          ? expenseProvider.expenses
              .where((e) => e.date.month == monthIndex && e.date.year == _selectedYear)
              .toList()
          : expenseProvider.expenses
              .where((e) => e.date.year == _selectedYear).toList();
      await PdfExportService.shareReport(
        allExpenses: expenseProvider.allExpenses,
        filteredExpenses: monthExpenses,
        plans: planProvider.plans,
        periodStartDay: settingsProvider.periodStartDay,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal export PDF: $e')),
        );
      }
    }
  }

  // ==========================================
  // TAB 2: TAHUNAN (Tren & Riwayat)
  // ==========================================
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

    final chartData = monthlyExpenses.entries.map((e) {
      return YearlyChartData(
        month: Constants.months[e.key - 1].substring(0, 3),
        expense: e.value,
        income: monthlyIncomes[e.key] ?? 0,
        monthIndex: e.key,
      );
    }).toList();

    final monthsSoFar = year < DateTime.now().year ? 12 : DateTime.now().month;
    final totalExpenseYear = monthlyExpenses.values.fold(0.0, (sum, v) => sum + v);
    final totalIncomeYear = monthlyIncomes.values.fold(0.0, (sum, v) => sum + v);
    final averageMonthlyExpense =
        monthsSoFar > 0 ? totalExpenseYear / monthsSoFar : 0.0;
    final averageMonthlyIncome =
        monthsSoFar > 0 ? totalIncomeYear / monthsSoFar : 0.0;

    final activeExpenseMonths =
        monthlyExpenses.entries.where((e) => e.value > 0).toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    final highestMonth =
        activeExpenseMonths.isNotEmpty ? activeExpenseMonths.first : null;

    // YoY comparison
    final prevTotalExpense = prevExpenses.values.fold(0.0, (sum, v) => sum + v);
    final prevTotalIncome = prevIncomes.values.fold(0.0, (sum, v) => sum + v);
    final expenseChange = prevTotalExpense > 0
        ? ((totalExpenseYear - prevTotalExpense) / prevTotalExpense * 100)
        : 0.0;
    final incomeChange = prevTotalIncome > 0
        ? ((totalIncomeYear - prevTotalIncome) / prevTotalIncome * 100)
        : 0.0;

    // Kekayaan: saldo all-time + total goal
    final allTimeBal = analysisProvider.allTimeBalance;
    final totalGoals =
        planProvider.plans.fold<double>(0, (sum, p) => sum + p.currentAmount);

    // Net saving tabungan bulan berjalan
    final now = DateTime.now();
    final thisMonthSavings = expenseProvider.allExpenses
        .where((e) =>
            e.type == 'expense' &&
            e.category == 'Tabungan' &&
            e.date.month == now.month &&
            e.date.year == now.year)
        .fold<double>(0, (sum, e) => sum + e.amount);
    final thisMonthWithdrawals = expenseProvider.allExpenses
        .where((e) =>
            e.type == 'income' &&
            e.category == 'Tabungan' &&
            e.date.month == now.month &&
            e.date.year == now.year)
        .fold<double>(0, (sum, e) => sum + e.amount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ReportYearPicker(
            selectedYear: year,
            onChanged: (value) => setState(() => _selectedYear = value),
          ),
          const SizedBox(height: 16),
          if (year < DateTime.now().year)
            YoyComparisonCard(
              expenseChange: expenseChange,
              incomeChange: incomeChange,
              compareYear: prevYear,
            ),
          if (year < DateTime.now().year) const SizedBox(height: 16),
          YearlyBarChart(data: chartData),
          const SizedBox(height: 20),
          CashFlowChart(data: chartData),
          const SizedBox(height: 20),
          ReportStatGrid(
            avgExpense: averageMonthlyExpense,
            avgIncome: averageMonthlyIncome,
            highestMonth: highestMonth?.key,
            highestValue: highestMonth?.value ?? 0,
          ),
          const SizedBox(height: 24),
          WealthSummaryCard(
            allTimeBalance: allTimeBal,
            totalGoals: totalGoals,
          ),
          const SizedBox(height: 24),
          MonthlyCashflowList(
            monthlyExpenses: monthlyExpenses,
            monthlyIncomes: monthlyIncomes,
            allExpenses: expenseProvider.allExpenses,
            year: year,
          ),
          const SizedBox(height: 24),
          GoalsSummaryCard(
            plans: planProvider.plans,
            netSaving: thisMonthSavings - thisMonthWithdrawals,
          ),
          const SizedBox(height: 40),
        ].animate(interval: 50.ms).fadeIn(duration: 400.ms, curve: Curves.easeOut).slideY(begin: 0.1, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
      ),
    );
  }

  // Helper untuk data Donut Chart
  List<ChartData> _prepareChartData(AnalysisProvider provider) {
    final categoryData = provider.getCategoryDataForChart();
    final chartData = <ChartData>[];

    categoryData.forEach((category, amount) {
      if (amount > 0) {
        final color = Constants.getCategoryStyle(category).color;
        chartData.add(
          ChartData(category, amount, color),
        );
      }
    });

    if (chartData.isEmpty) {
      chartData.add(ChartData('Tidak ada data', 1.0, Colors.grey[300]!));
    }
    return chartData;
  }

  List<ChartData> _prepareIncomeChartData(AnalysisProvider provider) {
    final categoryData = provider.getIncomeCategoryDataForChart();
    final chartData = <ChartData>[];

    categoryData.forEach((category, amount) {
      if (amount > 0) {
        final color = Constants.getCategoryStyle(category).color;
        chartData.add(
          ChartData(category, amount, color),
        );
      }
    });

    if (chartData.isEmpty) {
      chartData.add(ChartData('Tidak ada data', 1.0, Colors.grey[300]!));
    }
    return chartData;
  }
}
