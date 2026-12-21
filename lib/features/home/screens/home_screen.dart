import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/filter_bottom_sheet.dart';
import 'package:money_tracker/shared/widgets/month_picker_button.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/period_helper.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import '../widgets/home_hero_card.dart';
import '../widgets/today_budget_card.dart';
import '../widgets/transaction_list_view.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onAddExpenseTap;
  final VoidCallback? onScanTap;
  final VoidCallback? onSavingsTap;
  final VoidCallback? onAiTap;
  final VoidCallback? onManageBudgetTap;
  final bool isActive;

  const HomeScreen({
    super.key,
    this.onAddExpenseTap,
    this.onScanTap,
    this.onSavingsTap,
    this.onAiTap,
    this.onManageBudgetTap,
    this.isActive = true,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showKekayaanMode = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.requestPermissions();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final payDay = context.select<SettingsProvider, int>(
      (s) => s.periodStartDay,
    );
    return Consumer<ExpenseProvider>(
      builder: (context, provider, child) {
        final isCurrentMonth =
            provider.selectedYear == DateTime.now().year &&
            provider.selectedMonthFilter.index == DateTime.now().month - 1;
        final periodLabelOverride =
            (payDay > 1 && isCurrentMonth)
                ? PeriodHelper.formatPeriodRange(payDay)
                : null;
        final hasActiveFilter =
            provider.startDate != null ||
            provider.minAmount != null ||
            provider.selectedSortFilter != SortFilter.newest;
        final filterSignature =
            '${provider.selectedYear}_${provider.selectedMonthFilter.name}_'
            '${provider.selectedSortFilter.name}_'
            '${provider.startDate?.millisecondsSinceEpoch ?? 0}_'
            '${provider.minAmount ?? 0}';

        return CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 1. AppBar kaca transparan dengan pill periode + badge total transaksi
            SliverAppBar(
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              backgroundColor: Colors.transparent,
              expandedHeight: 56.0,
              floating: false,
              pinned: true,
              elevation: 0,
              centerTitle: false,
              titleSpacing: 20,
              title: MonthPickerButton(
                selectedMonth: provider.selectedMonthFilter,
                selectedYear: provider.selectedYear,
                labelOverride: periodLabelOverride,
                onMonthChanged:
                    (month, year) => provider.setMonthFilter(month, year: year),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.white),
                      ),
                      child: Text(
                        '${provider.expenses.length} transaksi',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.electricCobalt,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 2. Hero Open Glass + Quick Actions
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: HomeHeroCard(
                  showKekayaanMode: _showKekayaanMode,
                  onModeChanged:
                      (value) => setState(() => _showKekayaanMode = value),
                  hasActiveFilter: hasActiveFilter,
                  isActive: widget.isActive,
                  onFilterTap: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      backgroundColor: AppTheme.sheetSurface,
                      barrierColor: AppTheme.sheetBarrier,
                      shape: AppTheme.sheetShape,
                      clipBehavior: Clip.antiAlias,
                      builder: (context) => const FilterBottomSheet(),
                    );
                  },
                  onAddExpenseTap: widget.onAddExpenseTap,
                  onScanTap: widget.onScanTap,
                  onSavingsTap: widget.onSavingsTap,
                  onAiTap: widget.onAiTap,
                ),
              ),
            ),

            // 2b. Jatah Hari Ini
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: TodayBudgetCard(
                  onManageBudgetTap: widget.onManageBudgetTap,
                ),
              ),
            ),

            // 3. List Transaksi
            TransactionListView(
              expenses: provider.expenses,
              filterSignature: filterSignature,
              isActive: widget.isActive,
            ),
          ],
        );
      },
    );
  }
}
