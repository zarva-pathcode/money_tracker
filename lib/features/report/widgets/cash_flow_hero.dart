import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/utils/constants.dart';

/// Kartu hero ringkasan arus kas: pemasukan, pengeluaran, dan sisa bersih
/// dengan badge Surplus/Defisit.
class CashFlowHero extends StatelessWidget {
  final double incomeTotal;
  final double expenseTotal;
  final double netFlow;
  final NumberFormat currency;

  const CashFlowHero({
    super.key,
    required this.incomeTotal,
    required this.expenseTotal,
    required this.netFlow,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final isSurplus = netFlow >= 0;
    final rate = incomeTotal > 0 ? netFlow / incomeTotal : 0.0;
    final badgeColor = isSurplus ? Colors.green.shade700 : Colors.red.shade700;
    final badgeBg = isSurplus ? Colors.green.shade50 : Colors.red.shade50;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _FlowItem(
                  icon: FontAwesomeIcons.arrowDown,
                  label: 'Pemasukan',
                  value: '+ ${currency.format(incomeTotal)}',
                  color: Colors.green.shade700,
                ),
              ),
              Container(width: 1, height: 44, color: Colors.grey[200]),
              Expanded(
                child: _FlowItem(
                  icon: FontAwesomeIcons.arrowUp,
                  label: 'Pengeluaran',
                  value: '- ${currency.format(expenseTotal)}',
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ),
          Divider(color: Colors.grey[100], thickness: 1.5, height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Arus Kas Bersih',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isSurplus
                      ? 'Surplus ${(rate * 100).toStringAsFixed(0)}%'
                      : 'Defisit',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              currency.format(netFlow),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: isSurplus ? Colors.black87 : Colors.red[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowItem extends StatelessWidget {
  final FaIconData icon;
  final String label;
  final String value;
  final Color color;

  const _FlowItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: FaIcon(icon, size: 14, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: color,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Pill highlight kategori terbesar di bawah chart distribusi.
class TopCategoryPill extends StatelessWidget {
  final String categoryName;
  final double amount;
  final double percent;
  final NumberFormat currency;

  const TopCategoryPill({
    super.key,
    required this.categoryName,
    required this.amount,
    required this.percent,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final style = Constants.getCategoryStyle(categoryName);
    final color = style.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          FaIcon(FontAwesomeIcons.trophy, size: 16, color: Colors.amber[700]),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Terbesar bulan ini',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                Text(
                  '$categoryName • ${(percent * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Text(
            currency.format(amount),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
