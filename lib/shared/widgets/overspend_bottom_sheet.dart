import 'package:flutter/material.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/overspend_service.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';

/// Bottom sheet alokasi penarikan tabungan saat saldo kas kurang (Sheet 10).
class OverspendBottomSheet extends StatefulWidget {
  final double shortfall;
  final List<PlanItem> plans;
  final double totalPlansBalance;

  const OverspendBottomSheet({
    super.key,
    required this.shortfall,
    required this.plans,
    required this.totalPlansBalance,
  });

  @override
  State<OverspendBottomSheet> createState() => _OverspendBottomSheetState();
}

class _OverspendBottomSheetState extends State<OverspendBottomSheet> {
  late Map<String, double> _allocations;
  late Map<String, bool> _selected;
  late Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _allocations = OverspendService.calculateProportionalAllocation(
      plans: widget.plans,
      shortfall: widget.shortfall,
      totalPlansBalance: widget.totalPlansBalance,
    );
    _selected = {};
    _controllers = {};

    for (final plan in widget.plans) {
      final amount = _allocations[plan.id] ?? 0;
      _selected[plan.id] = amount > 0;
      _controllers[plan.id] = TextEditingController(
        text: amount > 0
            ? Formatters.formatNumberInput(amount.toStringAsFixed(0))
            : '',
      );
    }
  }

  void _rebalance() {
    final selectedIds =
        _selected.entries.where((e) => e.value).map((e) => e.key).toList();
    if (selectedIds.isEmpty) return;

    final selectedPlans =
        widget.plans.where((p) => selectedIds.contains(p.id)).toList();

    final rebalanced = OverspendService.calculateProportionalAllocation(
      plans: selectedPlans,
      shortfall: widget.shortfall,
      totalPlansBalance:
          selectedPlans.fold<double>(0, (sum, p) => sum + p.currentAmount),
    );

    for (final id in selectedIds) {
      _allocations[id] = rebalanced[id] ?? 0;
      final amount = _allocations[id]!;
      _controllers[id]?.text = amount > 0
          ? Formatters.formatNumberInput(amount.toStringAsFixed(0))
          : '';
    }
  }

  void _togglePlan(String id) {
    setState(() {
      _selected[id] = !(_selected[id] ?? false);
      if (!_selected[id]!) {
        _allocations[id] = 0;
        _controllers[id]?.text = '';
      } else {
        final plan = widget.plans.firstWhere((p) => p.id == id);
        final autoAmount = plan.currentAmount > widget.shortfall
            ? widget.shortfall
            : plan.currentAmount;
        _allocations[id] = autoAmount;
        _controllers[id]?.text =
            Formatters.formatNumberInput(autoAmount.toStringAsFixed(0));
        _rebalance();
      }
    });
  }

  void _updateAmount(String id, String value) {
    final amount = Formatters.parseFormattedNumber(value);
    final plan = widget.plans.firstWhere((p) => p.id == id);
    final clamped = amount.clamp(0.0, plan.currentAmount);
    setState(() {
      _allocations[id] = clamped;
      _controllers[id]?.text = clamped > 0
          ? Formatters.formatNumberInput(clamped.toStringAsFixed(0))
          : '';
      _selected[id] = clamped > 0;
    });
  }

  double get _totalAllocated =>
      _allocations.values.fold(0.0, (sum, v) => sum + v);

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalAllocated = _totalAllocated;
    final isInsufficientTotalSavings =
        widget.totalPlansBalance < widget.shortfall;
    final targetAmount =
        isInsufficientTotalSavings ? widget.totalPlansBalance : widget.shortfall;
    final isMatch = isInsufficientTotalSavings
        ? (totalAllocated > 0 &&
            totalAllocated <= widget.totalPlansBalance + 0.01)
        : (totalAllocated > 0 &&
            (totalAllocated - widget.shortfall).abs() < 1);
    final diff = targetAmount - totalAllocated;
    final statusColor =
        isMatch ? AppTheme.emeraldPositive : AppTheme.redDanger;

    return AppGlassSheet(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: const Text(
                'Saldo Kas Kurang',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepInk,
                ),
              ),
              trailing: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    'Batal',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.slateText,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Formatters.formatCurrency(widget.shortfall),
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    color: AppTheme.redDanger,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isInsufficientTotalSavings
                  ? 'Total tabungan lebih kecil dari kekurangan; sisa membuat saldo periode negatif'
                  : 'ambil dari tabungan untuk menutup selisih',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.slateText,
              ),
            ),
            const SizedBox(height: 14),
            AppGlassSheet.hairlineDivider(),
            if (widget.plans.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(
                  child: Text(
                    'Tidak ada tabungan untuk ditarik',
                    style: TextStyle(color: AppTheme.slateText, fontSize: 13),
                  ),
                ),
              )
            else
              for (int i = 0; i < widget.plans.length; i++) ...[
                _GoalAllocationRow(
                  plan: widget.plans[i],
                  isSelected: _selected[widget.plans[i].id] ?? false,
                  controller: _controllers[widget.plans[i].id]!,
                  onToggle: () => _togglePlan(widget.plans[i].id),
                  onChanged: (v) => _updateAmount(widget.plans[i].id, v),
                ),
                if (i < widget.plans.length - 1)
                  AppGlassSheet.hairlineDivider(),
              ],
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isMatch
                        ? 'Alokasi pas ${Formatters.formatCurrency(totalAllocated)}'
                        : (diff > 1
                            ? 'Alokasi ${Formatters.formatCurrency(totalAllocated)} (kurang ${Formatters.formatCurrency(diff)})'
                            : 'Alokasi ${Formatters.formatCurrency(totalAllocated)} (lebih ${Formatters.formatCurrency(diff.abs())})'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: isMatch
                    ? () => Navigator.pop(context, _allocations)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.electricCobalt,
                  foregroundColor: AppTheme.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Tarik & Simpan Transaksi',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalAllocationRow extends StatelessWidget {
  final PlanItem plan;
  final bool isSelected;
  final TextEditingController controller;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;

  const _GoalAllocationRow({
    required this.plan,
    required this.isSelected,
    required this.controller,
    required this.onToggle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              color: isSelected ? AppTheme.electricCobalt : AppTheme.mutedText,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: isSelected
                          ? AppTheme.deepInk
                          : AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tersedia ${Formatters.formatCurrency(plan.currentAmount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slateText,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 114,
                child: TextField(
                  controller: controller,
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.deepInk,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.85),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppTheme.electricCobalt.withValues(alpha: 0.4),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppTheme.electricCobalt.withValues(alpha: 0.35),
                      ),
                    ),
                    prefixText: 'Rp ',
                    prefixStyle: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.slateText,
                    ),
                  ),
                  onChanged: onChanged,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
