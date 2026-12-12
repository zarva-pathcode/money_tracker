import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';

/// Grid 2x2 statistik tahunan: rata-rata pengeluaran/pemasukan,
/// bulan paling boros, dan surplus rata-rata.
class ReportStatGrid extends StatelessWidget {
  final double avgExpense;
  final double avgIncome;
  final int? highestMonth;
  final double highestValue;

  const ReportStatGrid({
    super.key,
    required this.avgExpense,
    required this.avgIncome,
    required this.highestMonth,
    required this.highestValue,
  });

  @override
  Widget build(BuildContext context) {
    final surplus = avgIncome - avgExpense;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                'Rata-rata Masuk',
                avgIncome,
                Icons.arrow_downward_rounded,
                AppTheme.emeraldPositive,
                AppTheme.emeraldTint,
                suffix: '/bln',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                'Rata-rata Keluar',
                avgExpense,
                Icons.arrow_upward_rounded,
                AppTheme.electricCobalt,
                AppTheme.cobaltTint,
                suffix: '/bln',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                'Paling Boros',
                highestValue,
                Icons.warning_amber_rounded,
                AppTheme.redDanger,
                AppTheme.redTint,
                subtitle:
                    highestMonth != null
                        ? Constants.months[highestMonth! - 1]
                        : '-',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                'Surplus Rata-rata',
                surplus > 0 ? surplus : 0,
                Icons.savings_rounded,
                surplus > 0 ? AppTheme.deepInk : AppTheme.mutedText,
                AppTheme.scaffoldBg,
                subtitle:
                    surplus > 0
                        ? 'Positif'
                        : (surplus < 0 ? 'Defisit' : 'Imbang'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final double value;
  final IconData icon;
  final Color color;
  final Color tintColor;
  final String? subtitle;
  final String suffix;

  const _StatCard(
    this.title,
    this.value,
    this.icon,
    this.color,
    this.tintColor, {
    this.subtitle,
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 1,
    );

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tintColor,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.slateText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${currencyFormat.format(value)}$suffix',
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppTheme.deepInk,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: tintColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
