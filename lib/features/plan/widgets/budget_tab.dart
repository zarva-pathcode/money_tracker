import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/period_helper.dart';
import 'add_budget_bottom_sheet.dart';

class BudgetTab extends StatelessWidget {
  const BudgetTab({super.key});

  double _computePeriodPacing(int payDay) {
    final now = DateTime.now();
    final start = PeriodHelper.getPeriodStart(payDay, now: now);
    final end = PeriodHelper.getPeriodEnd(payDay, now: now);
    final totalDays = end.difference(start).inDays + 1;
    final elapsedDays = now.difference(start).inDays + 1;
    if (totalDays <= 0) return 0.5;
    return (elapsedDays / totalDays).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetProvider>(
      builder: (context, budgetProvider, _) {
        final budgets = budgetProvider.budgets;

        if (budgets.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppTheme.cobaltTint,
                      shape: BoxShape.circle,
                    ),
                    child: const FaIcon(
                      FontAwesomeIcons.chartPie,
                      size: 46,
                      color: AppTheme.electricCobalt,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Belum ada anggaran dibuat',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Atur batas pengeluaran per kategori untuk menjaga arus kasmu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => const AddBudgetBottomSheet(),
                      );
                    },
                    icon: const FaIcon(FontAwesomeIcons.plus, size: 15),
                    label: const Text('Buat Anggaran Pertama'),
                  ),
                ],
              ).animate().fadeIn(duration: 360.ms),
            ),
          );
        }

        final payDay = context.watch<SettingsProvider>().periodStartDay;
        final totalBudget = budgetProvider.totalBudget;
        final totalSpent = budgetProvider.totalSpentForPeriod(payDay);
        final overallProgress =
            totalBudget > 0 ? (totalSpent / totalBudget).clamp(0.0, 1.0) : 0.0;
        final pacingProgress = _computePeriodPacing(payDay);
        final smartInfo = budgetProvider.getSmartDailyBudgetInfo(payDay);

        final compactFormat = NumberFormat.compactCurrency(
          locale: 'id_ID',
          symbol: 'Rp ',
          decimalDigits: 0,
        );

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Hero Semi-Circular Arc Gauge (180°)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: GlassCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  borderRadius: 26,
                  child: Column(
                    children: [
                      const Text(
                        'JATAH HARIAN DINAMIS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.slateText,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      BudgetArcGauge(
                        progress: overallProgress,
                        pacingProgress: pacingProgress,
                        centerValue:
                            compactFormat.format(smartInfo.globalDailyAllowance),
                        centerSubtitle:
                            'per hari · sisa ${smartInfo.remainingDays} hr',
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.scaffoldBg,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Terpakai ${compactFormat.format(totalSpent)} (${(overallProgress * 100).round()}%)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.deepInk,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: AppTheme.cobaltTint,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Batas ${compactFormat.format(totalBudget)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.electricCobalt,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 360.ms),
              ),
            ),

            // Daftar Kartu Anggaran Kategori
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final budget = budgets[index];
                  final spentAmount = budgetProvider.spentForCategory(
                    budget.category,
                    payDay: payDay,
                  );
                  return _buildBudgetCard(
                    context,
                    budget,
                    spentAmount,
                    pacingProgress,
                    compactFormat,
                  )
                      .animate(delay: (index * 45).ms)
                      .fadeIn(duration: 320.ms)
                      .slideY(begin: 0.08, end: 0, duration: 320.ms);
                }, childCount: budgets.length),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 116)),
          ],
        );
      },
    );
  }

  Widget _buildBudgetCard(
    BuildContext context,
    BudgetItem budget,
    double spentAmount,
    double pacingProgress,
    NumberFormat compactFormat,
  ) {
    final categoryData = Constants.getCategoryStyle(budget.category);
    final rawRatio =
        budget.limitAmount > 0 ? (spentAmount / budget.limitAmount) : 0.0;
    final progress = rawRatio.clamp(0.0, 1.0);
    final thresholdPct = budget.threshold / 100;

    final isOver = rawRatio >= 1.0;
    final isWarning = !isOver && rawRatio >= thresholdPct;

    final accentColor = isOver
        ? AppTheme.redDanger
        : (isWarning ? AppTheme.amberWarning : AppTheme.electricCobalt);
    final badgeBg = isOver
        ? AppTheme.redTint
        : (isWarning ? AppTheme.amberTint : AppTheme.cobaltTint);

    final badgeLabel = isOver
        ? '+${compactFormat.format(spentAmount - budget.limitAmount)}'
        : '${(rawRatio * 100).round()}%';

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: FaIcon(
                    categoryData.icon,
                    color: accentColor,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.category,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.deepInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${compactFormat.format(spentAmount)} / ${compactFormat.format(budget.limitAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateText,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  size: 18,
                  color: AppTheme.mutedText,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => Padding(
                        padding: EdgeInsets.only(
                          bottom: MediaQuery.of(ctx).viewInsets.bottom,
                        ),
                        child: AddBudgetBottomSheet(budgetToEdit: budget),
                      ),
                    );
                  } else if (value == 'delete') {
                    _showDeleteDialog(context, budget);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Hapus',
                      style: TextStyle(color: AppTheme.redDanger),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          PacingProgressBar(
            progress: progress,
            pacingProgress: isOver ? null : pacingProgress,
            color: accentColor,
            height: 8,
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, BudgetItem budget) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Anggaran?'),
        content: Text(
          'Apakah Anda yakin ingin menghapus anggaran untuk kategori "${budget.category}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Provider.of<BudgetProvider>(
                context,
                listen: false,
              ).deleteBudget(budget.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Anggaran dihapus'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.redDanger),
            child: const Text('Hapus', style: TextStyle(color: AppTheme.white)),
          ),
        ],
      ),
    );
  }
}
