import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/features/planner/widgets/living_plan_adjustment.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';
import '../widgets/add_fund_bottom_sheet.dart';
import '../widgets/withdraw_fund_bottom_sheet.dart';
import '../widgets/add_budget_bottom_sheet.dart';
import 'package:money_tracker/features/plan/widgets/budget_tab.dart';
import 'add_plan_screen.dart';

class PlanScreen extends StatefulWidget {
  final bool isActive;

  const PlanScreen({super.key, this.isActive = true});

  @override
  State<PlanScreen> createState() => PlanScreenState();
}

class PlanScreenState extends State<PlanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.index = 0;
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  void resetToBudgetTab() {
    if (!mounted) return;
    if (_tabController.index != 0) {
      _tabController.animateTo(0);
    }
  }

  void switchToGoalsTab() {
    if (!mounted) return;
    if (_tabController.index != 1) {
      _tabController.animateTo(1);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddBudgetSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder: (context) => const AddBudgetBottomSheet(),
    );
  }

  void _confirmDeletePlan(BuildContext context, PlanItem plan) {
    final planProvider = Provider.of<PlanProvider>(context, listen: false);
    final expenseProvider = Provider.of<ExpenseProvider>(
      context,
      listen: false,
    );
    final messenger = ScaffoldMessenger.of(context);
    final message =
        plan.currentAmount > 0
            ? 'Yakin ingin menghapus target "${plan.title}"? Saldo terkumpul sebesar ${Formatters.formatRupiah(plan.currentAmount)} akan dikembalikan ke saldo dompet.'
            : 'Yakin ingin menghapus target "${plan.title}"?';

    showDialog(
      context: context,
      builder:
          (dialogCtx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Hapus Target?'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogCtx);
                  try {
                    await planProvider.deletePlan(
                      plan.id,
                      returnFundsToWallet: true,
                      expenseProvider: expenseProvider,
                    );
                  } catch (_) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Gagal menghapus target tabungan. Silakan coba lagi.',
                        ),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Hapus',
                  style: TextStyle(
                    color: AppTheme.redDanger,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
    );
  }

  void _showPlanOptions(BuildContext context, PlanItem plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.trackNeutral,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: Colors.transparent,
                  child: ListTile(
                    leading: const FaIcon(
                      FontAwesomeIcons.penToSquare,
                      size: 18,
                    ),
                    title: const Text('Edit Target Impian'),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddPlanScreen(planToEdit: plan),
                        ),
                      );
                    },
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: ListTile(
                    leading: const FaIcon(
                      FontAwesomeIcons.trashCan,
                      size: 18,
                      color: AppTheme.redDanger,
                    ),
                    title: const Text(
                      'Hapus Target',
                      style: TextStyle(color: AppTheme.redDanger),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _confirmDeletePlan(context, plan);
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    FinancialPlanProfile? activePlan;
    try {
      activePlan = Provider.of<FinancialPlanProvider>(context).activePlan;
    } on ProviderNotFoundException {
      activePlan = null;
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                systemOverlayStyle: SystemUiOverlayStyle.dark,
                backgroundColor: Colors.transparent,
                elevation: 0,
                pinned: true,
                floating: true,
                automaticallyImplyLeading: false,
                title: Text(
                  'Rencana',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.deepInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 18),
                    child: Tooltip(
                      message:
                          _tabController.index == 0
                              ? 'Buat Anggaran'
                              : 'Buat Target',
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.white.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.white),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.deepInk.withValues(alpha: 0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              if (_tabController.index == 0) {
                                _showAddBudgetSheet(context);
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const AddPlanScreen(),
                                  ),
                                );
                              }
                            },
                            child: const SizedBox(
                              width: 38,
                              height: 38,
                              child: Center(
                                child: FaIcon(
                                  FontAwesomeIcons.plus,
                                  size: 15,
                                  color: AppTheme.deepInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(64),
                  child: Container(
                    height: 44,
                    margin: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppTheme.white.withValues(alpha: 0.60),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: AppTheme.white.withValues(alpha: 0.9),
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.deepInk.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      labelColor: AppTheme.deepInk,
                      unselectedLabelColor: AppTheme.slateText,
                      labelStyle: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                      tabs: const [
                        Tab(text: 'Anggaran'),
                        Tab(text: 'Target Impian'),
                      ],
                    ),
                  ),
                ),
              ),
              if (activePlan != null)
                SliverToBoxAdapter(
                  child: ActivePlanSummaryCard(activePlan: activePlan),
                ),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            children: [
              BudgetTab(isActive: widget.isActive && _tabController.index == 0),
              _buildGoalsTab(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoalsTab(BuildContext context) {
    return Consumer<PlanProvider>(
      builder: (context, planProvider, _) {
        final plans = planProvider.plans;

        if (plans.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: StaggeredEntrance(
 active: widget.isActive && _tabController.index == 1,
                index: 0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: const BoxDecoration(
                        color: AppTheme.cobaltTint,
                        shape: BoxShape.circle,
                      ),
                      child: const FaIcon(
                        FontAwesomeIcons.piggyBank,
                        size: 46,
                        color: AppTheme.electricCobalt,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Belum ada target tabungan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.deepInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Mulai rencanakan masa depanmu sekarang.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppTheme.mutedText),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddPlanScreen(),
                          ),
                        );
                      },
                      icon: const FaIcon(FontAwesomeIcons.plus, size: 15),
                      label: const Text('Buat Target Pertama'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final totalCollected = plans.fold<double>(
          0,
          (sum, p) => sum + p.currentAmount,
        );

        final currencyFormat = NumberFormat.currency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );
        final compactFormat = NumberFormat.compactCurrency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );

        const segColors = [
          AppTheme.electricCobalt,
          AppTheme.skyAccent,
          Color(0xFF64748B),
          Color(0xFF94A3B8),
        ];

        final segments = List.generate(plans.length, (i) {
          final p = plans[i];
          return SplitSegment(
            value: p.currentAmount,
            color: segColors[i % segColors.length],
            label: p.title,
          );
        });

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Dark Ink Hero Card + Multi-Segment Composition Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: StaggeredEntrance(
 active: widget.isActive && _tabController.index == 1,
                  index: 0,
                  child: DarkInkCard(
                    padding: const EdgeInsets.all(20),
                    borderRadius: 26,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Total Dana Tersimpan',
                                style: TextStyle(
                                  color: AppTheme.white.withValues(alpha: 0.65),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.electricCobalt,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Text(
                                '${plans.length} Target',
                                style: const TextStyle(
                                  color: AppTheme.white,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        RollingNumberText(
                          value: totalCollected,
                          formatter: (v) => currencyFormat.format(v.round()),
                          alignment: Alignment.centerLeft,
                          style: const TextStyle(
                            color: AppTheme.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SegmentedSplitBar(
                          segments: segments,
                          height: 12,
                          emptyColor: AppTheme.white.withValues(alpha: 0.16),
                        ),
                        if (totalCollected > 0) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children:
                                plans.take(3).toList().asMap().entries.map((
                                  entry,
                                ) {
                                  final idx = entry.key;
                                  final p = entry.value;
                                  final pct =
                                      ((p.currentAmount / totalCollected) * 100)
                                          .round();
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color:
                                              segColors[idx % segColors.length],
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${p.title} $pct%',
                                        style: TextStyle(
                                          color: AppTheme.white.withValues(
                                            alpha: 0.8,
                                          ),
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: AppTheme.tabularFigures,
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Daftar Kartu Target dengan Radial Progress Rings
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final plan = plans[index];
                  final ringColor = segColors[index % segColors.length];
                  return StaggeredEntrance(
 active: widget.isActive && _tabController.index == 1,
                    index: index + 1,
                    child: _buildGoalCard(
                      context,
                      plan,
                      ringColor,
                      currencyFormat,
                      compactFormat,
                    ),
                  );
                }, childCount: plans.length),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 116)),
          ],
        );
      },
    );
  }

  Widget _buildGoalCard(
    BuildContext context,
    PlanItem plan,
    Color ringColor,
    NumberFormat currencyFormat,
    NumberFormat compactFormat,
  ) {
    final isCompleted = plan.progressPercentage >= 1.0;
    final shortage = (plan.targetAmount - plan.currentAmount).clamp(
      0.0,
      double.infinity,
    );
    final pct = (plan.progressPercentage * 100).clamp(0, 100).round();

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      borderRadius: 24,
      child: Column(
        children: [
          Row(
            children: [
              RadialGoalRing(
                progress: plan.progressPercentage,
                color: isCompleted ? AppTheme.emeraldPositive : ringColor,
                label: '$pct%',
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepInk,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    RollingNumberText(
                      value: plan.currentAmount,
                      formatter:
                          (v) =>
                              '${currencyFormat.format(v.round())} / ${currencyFormat.format(plan.targetAmount)}',
                      alignment: Alignment.centerLeft,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.slateText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isCompleted
                                ? AppTheme.emeraldTint
                                : AppTheme.cobaltTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isCompleted
                            ? 'Target Tercapai'
                            : 'Kurang ${compactFormat.format(shortage)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color:
                              isCompleted
                                  ? AppTheme.emeraldPositive
                                  : AppTheme.electricCobalt,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const FaIcon(
                  FontAwesomeIcons.ellipsisVertical,
                  size: 16,
                  color: AppTheme.mutedText,
                ),
                onPressed: () => _showPlanOptions(context, plan),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: () => _showAddFundDialog(context, plan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.deepInk,
                      foregroundColor: AppTheme.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      '+ Setor',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed:
                        plan.currentAmount > 0
                            ? () => _showWithdrawDialog(context, plan)
                            : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.slateText,
                      disabledForegroundColor: AppTheme.mutedText.withValues(
                        alpha: 0.5,
                      ),
                      backgroundColor: AppTheme.scaffoldBg,
                      side: const BorderSide(color: AppTheme.trackNeutral),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      '− Tarik',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddFundDialog(BuildContext context, PlanItem plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder: (context) => AddFundBottomSheet(plan: plan),
    );
  }

  void _showWithdrawDialog(BuildContext context, PlanItem plan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder: (_) => WithdrawFundBottomSheet(plan: plan),
    );
  }
}
