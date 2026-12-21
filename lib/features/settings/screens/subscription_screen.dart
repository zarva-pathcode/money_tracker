import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import '../widgets/subscription_candidate_sheet.dart';
import '../widgets/subscription_form_sheet.dart';
import '../widgets/subscription_payment_dialog.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshCandidates();
    });
  }

  Future<void> _refreshCandidates() async {
    if (!mounted) return;
    final expenses = context.read<ExpenseProvider>().allExpenses;
    await context.read<SubscriptionProvider>().refreshCandidates(expenses);
  }

  Future<void> _openForm({Subscription? initial}) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) {
        return SubscriptionFormSheet(
          initial: initial,
          onSubmit: (subscription) async {
            await sheetContext.read<SubscriptionProvider>().add(subscription);
          },
        );
      },
    );
    await _refreshCandidates();
  }

  Future<void> _openCandidates() async {
    final provider = context.read<SubscriptionProvider>();
    final candidates = List<SubscriptionCandidate>.from(provider.candidates);
    if (candidates.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.sheetSurface,
      barrierColor: AppTheme.sheetBarrier,
      shape: AppTheme.sheetShape,
      clipBehavior: Clip.antiAlias,
      builder:
          (_) => SubscriptionCandidateSheet(
            candidates: candidates,
            onConfirm:
                (candidate) => _openForm(initial: candidate.toSubscription()),
            onIgnore: provider.ignoreCandidate,
          ),
    );
    await _refreshCandidates();
  }

  Future<void> _confirmDelete(Subscription sub) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Hapus langganan?'),
            content: Text(
              '"${sub.title}" akan dihapus dan pengingatnya dibatalkan.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<SubscriptionProvider>().delete(sub.key);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<void> _markPaid(Subscription sub) async {
    final recordExpense = await showSubscriptionPaymentDialog(context);
    if (recordExpense == null || !mounted) return;

    if (recordExpense) {
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder:
              (_) => AddExpenseScreen(
                preSelectedCategory: sub.category,
                preFilledAmount: sub.amount,
                preFilledNote: sub.title,
                preFilledDate: DateTime.now(),
                allowSubscriptionToggle: false,
              ),
        ),
      );
      if (saved != true || !mounted) return;
    }

    try {
      await context.read<SubscriptionProvider>().markPaid(sub.key);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mapTransactionError(error))));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SubscriptionProvider>();
    final visibleSubs =
        provider.subscriptions
            .where((sub) => sub.isConfirmed && !sub.isIgnored)
            .toList();
    final activeSubs = visibleSubs.where((sub) => sub.isActive).toList();
    final candidates = provider.candidates;
    final monthly = activeSubs
        .where((sub) => sub.frequency == SubscriptionFrequency.monthly)
        .fold<double>(0, (sum, sub) => sum + sub.amount);
    final yearly = activeSubs
        .where((sub) => sub.frequency == SubscriptionFrequency.yearly)
        .fold<double>(0, (sum, sub) => sum + sub.amount);
    final averageMonthly = monthly + (yearly / 12);

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      body: PastelMeshBackground(
        child: Column(
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: const Text(
                'Langganan Rutin',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontWeight: FontWeight.w800,
                ),
              ),
              iconTheme: const IconThemeData(color: AppTheme.deepInk),
              actions: [
                IconButton(
                  key: const Key('add_subscription_button'),
                  tooltip: 'Tambah langganan',
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            Expanded(
              child:
                  visibleSubs.isEmpty && candidates.isEmpty
                      ? _EmptyState(onAdd: () => _openForm())
                      : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          if (visibleSubs.isNotEmpty)
                            _HeroCard(
                              averageMonthly: averageMonthly,
                              monthly: monthly,
                              yearly: yearly,
                              activeCount: activeSubs.length,
                            ),
                          if (candidates.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _CandidateBanner(
                              count: candidates.length,
                              onTap: _openCandidates,
                            ),
                          ],
                          if (visibleSubs.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            ...visibleSubs.map(
                              (sub) => _SubscriptionCard(
                                sub: sub,
                                onEdit: () => _openForm(initial: sub),
                                onToggle:
                                    () => provider.setActive(
                                      sub.key,
                                      !sub.isActive,
                                    ),
                                onDelete: () => _confirmDelete(sub),
                                onMarkPaid: () => _markPaid(sub),
                              ),
                            ),
                          ],
                        ],
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final double averageMonthly;
  final double monthly;
  final double yearly;
  final int activeCount;

  const _HeroCard({
    required this.averageMonthly,
    required this.monthly,
    required this.yearly,
    required this.activeCount,
  });

  @override
  Widget build(BuildContext context) {
    return DarkInkCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Komitmen Rutin',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.electricCobalt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$activeCount Aktif',
                  style: const TextStyle(
                    color: AppTheme.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Formatters.formatCurrency(averageMonthly),
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                color: AppTheme.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Rata-rata per bulan · Bulanan ${Formatters.formatCurrency(monthly)}'
            ' · Tahunan ${Formatters.formatCurrency(yearly)}',
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _CandidateBanner extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _CandidateBanner({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.electricCobalt.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome_outlined,
              size: 18,
              color: AppTheme.electricCobalt,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count kandidat langganan',
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Tinjau pola transaksi yang terlihat berulang.',
                  style: TextStyle(color: AppTheme.slateText, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            key: const Key('subscription_review_candidates'),
            onPressed: onTap,
            child: const Text('Tinjau'),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  final Subscription sub;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onMarkPaid;

  const _SubscriptionCard({
    required this.sub,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
    required this.onMarkPaid,
  });

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(sub.category);
    final frequencyLabel =
        sub.frequency == SubscriptionFrequency.monthly ? '/bulan' : '/tahun';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      sub.nextDueDate.year,
      sub.nextDueDate.month,
      sub.nextDueDate.day,
    );
    final isOverdue = sub.isActive && due.isBefore(today);

    return Container(
      key: Key('subscription_item_${sub.key}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 20,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: FaIcon(style.icon, color: style.color, size: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sub.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppTheme.deepInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${sub.category} · '
                            '${Formatters.formatDate(sub.nextDueDate)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.slateText,
                            ),
                          ),
                          if (!sub.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.amberTint,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Pause',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.amberWarning,
                                ),
                              ),
                            )
                          else if (isOverdue)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.redTint,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Terlambat',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.redDanger,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  key: Key('subscription_menu_${sub.key}'),
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        onEdit();
                        break;
                      case 'toggle':
                        onToggle();
                        break;
                      case 'delete':
                        onDelete();
                        break;
                    }
                  },
                  itemBuilder:
                      (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: 'toggle',
                          child: Text(sub.isActive ? 'Pause' : 'Aktifkan'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus'),
                        ),
                      ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${Formatters.formatCurrency(sub.amount)}$frequencyLabel',
                      maxLines: 1,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTheme.deepInk,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: Key('subscription_mark_paid_${sub.key}'),
                  tooltip: 'Tandai sudah dibayar',
                  visualDensity: VisualDensity.compact,
                  onPressed: onMarkPaid,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 20,
                    color: AppTheme.slateText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const FaIcon(
              FontAwesomeIcons.receipt,
              size: 48,
              color: AppTheme.mutedText,
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada langganan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.deepInk,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tambahkan langganan manual, atau konfirmasi kandidat dari transaksi berulang.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              key: const Key('add_subscription_empty_button'),
              onPressed: onAdd,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.deepInk,
                foregroundColor: AppTheme.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Langganan'),
            ),
          ],
        ),
      ),
    );
  }
}
