import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/budget_error_mapper.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/period_helper.dart';
import 'add_budget_bottom_sheet.dart';

class BudgetTab extends StatelessWidget {
  final bool isActive;

  const BudgetTab({super.key, this.isActive = true});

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
              child: StaggeredEntrance(
 active: isActive,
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
                          useSafeArea: true,
                          backgroundColor: AppTheme.sheetSurface,
                          barrierColor: AppTheme.sheetBarrier,
                          shape: AppTheme.sheetShape,
                          clipBehavior: Clip.antiAlias,
                          builder: (context) => const AddBudgetBottomSheet(),
                        );
                      },
                      icon: const FaIcon(FontAwesomeIcons.plus, size: 15),
                      label: const Text('Buat Anggaran Pertama'),
                    ),
                  ],
                ),
              ),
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
                child: StaggeredEntrance(
 active: isActive,
                  index: 0,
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
                          centerValue: compactFormat.format(
                            smartInfo.globalDailyAllowance,
                          ),
                          centerSubtitle:
                              'per hari · sisa ${smartInfo.remainingDays} hr',
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.scaffoldBg,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                alignment: Alignment.center,
                                child: RollingNumberText(
                                  value: totalSpent,
                                  formatter: (v) {
                                    final pct =
                                        totalBudget > 0
                                            ? ((v / totalBudget).clamp(0.0, 1.0) *
                                                    100)
                                                .round()
                                            : 0;
                                    return 'Terpakai ${compactFormat.format(v.round())} ($pct%)';
                                  },
                                  alignment: Alignment.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.deepInk,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.cobaltTint,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                alignment: Alignment.center,
                                child: RollingNumberText(
                                  value: totalBudget,
                                  formatter:
                                      (v) =>
                                          'Batas ${compactFormat.format(v.round())}',
                                  alignment: Alignment.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.electricCobalt,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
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
                  CategoryAllowanceInfo? catInfo;
                  for (final c in smartInfo.categories) {
                    if (c.category == budget.category) {
                      catInfo = c;
                      break;
                    }
                  }
                  return StaggeredEntrance(
 active: isActive,
                    index: index + 1,
                    child: _buildBudgetCard(
                      context,
                      budget,
                      spentAmount,
                      pacingProgress,
                      compactFormat,
                      catInfo,
                    ),
                  );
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
    CategoryAllowanceInfo? catInfo,
  ) {
    final categoryData = Constants.getCategoryStyle(budget.category);
    final rawRatio =
        budget.limitAmount > 0 ? (spentAmount / budget.limitAmount) : 0.0;
    final progress = rawRatio.clamp(0.0, 1.0);
    final thresholdPct = budget.threshold / 100;

    final isOver = rawRatio >= 1.0;
    final isWarning = !isOver && rawRatio >= thresholdPct;

    final accentColor =
        isOver
            ? AppTheme.redDanger
            : (isWarning ? AppTheme.amberWarning : AppTheme.electricCobalt);
    final badgeBg =
        isOver
            ? AppTheme.redTint
            : (isWarning ? AppTheme.amberTint : AppTheme.cobaltTint);

    final badgeLabel =
        isOver
            ? '+${compactFormat.format(spentAmount - budget.limitAmount)}'
            : '${(rawRatio * 100).round()}%';

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      borderRadius: 22,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _showBudgetActionsSheet(context, budget),
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                        RollingNumberText(
                          value: spentAmount,
                          formatter: (v) {
                            final spentStr = compactFormat.format(v.round());
                            final limitStr = compactFormat.format(
                              budget.limitAmount,
                            );
                            if (catInfo == null) return '$spentStr / $limitStr';
                            return catInfo.isDailyOver
                                ? '$spentStr / $limitStr · Over'
                                : '$spentStr / $limitStr · ${compactFormat.format(catInfo.dailyPerDay)}/hr';
                          },
                          alignment: Alignment.centerLeft,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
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
        ),
      ),
    );
  }

  void _showBudgetActionsSheet(BuildContext context, BudgetItem budget) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder:
          (ctx) => Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: const BoxDecoration(
              color: AppTheme.sheetSurface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(top: BorderSide(color: AppTheme.sheetBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.mutedText.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  GlassCard(
                    padding: EdgeInsets.zero,
                    borderRadius: 20,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const FaIcon(
                            FontAwesomeIcons.penToSquare,
                            size: 17,
                            color: AppTheme.deepInk,
                          ),
                          title: const Text(
                            'Edit Anggaran',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.deepInk,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              backgroundColor: AppTheme.sheetSurface,
                              barrierColor: AppTheme.sheetBarrier,
                              shape: AppTheme.sheetShape,
                              clipBehavior: Clip.antiAlias,
                              builder:
                                  (sheetCtx) => AddBudgetBottomSheet(
                                    budgetToEdit: budget,
                                  ),
                            );
                          },
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        ListTile(
                          leading: const FaIcon(
                            FontAwesomeIcons.trashCan,
                            size: 17,
                            color: AppTheme.redDanger,
                          ),
                          title: const Text(
                            'Hapus Anggaran',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.redDanger,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            _showDeleteDialog(context, budget);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  void _showDeleteDialog(BuildContext context, BudgetItem budget) {
    final provider = Provider.of<BudgetProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    showDialog<void>(
      context: context,
      builder: (ctx) {
        var deleting = false;
        return StatefulBuilder(
          builder:
              (ctx, setDialogState) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: const Text('Hapus Anggaran?'),
                content: Text(
                  'Apakah Anda yakin ingin menghapus anggaran untuk kategori "${budget.category}"?',
                ),
                actions: [
                  TextButton(
                    onPressed: deleting ? null : () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed:
                        deleting
                            ? null
                            : () async {
                              setDialogState(() => deleting = true);
                              try {
                                await provider.deleteBudget(budget.id);
                                if (ctx.mounted) Navigator.pop(ctx);
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: const Text('Anggaran dihapus'),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                );
                              } catch (error) {
                                if (ctx.mounted) {
                                  setDialogState(() => deleting = false);
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      mapBudgetError(
                                        error,
                                        fallback:
                                            'Gagal menghapus anggaran. Silakan coba lagi.',
                                      ),
                                    ),
                                  ),
                                );
                              }
                            },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.redDanger,
                    ),
                    child:
                        deleting
                            ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  AppTheme.white,
                                ),
                              ),
                            )
                            : const Text(
                              'Hapus',
                              style: TextStyle(color: AppTheme.white),
                            ),
                  ),
                ],
              ),
        );
      },
    );
  }
}
