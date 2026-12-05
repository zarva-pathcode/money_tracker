import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/subscription_service.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final subs = expenseProvider.subscriptions;
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final totalMonthly = subs.fold<double>(
      0,
      (s, sub) => sub.isActive ? s + sub.amount : s,
    );
    final activeCount = subs.where((s) => s.isActive).length;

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
            ),
            Expanded(
              child:
                  subs.isEmpty
                      ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FaIcon(
                              FontAwesomeIcons.receipt,
                              size: 48,
                              color: AppTheme.mutedText,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Belum ada langganan terdeteksi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.deepInk,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Transaksi rutin akan terdeteksi otomatis',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.mutedText,
                              ),
                            ),
                          ],
                        ),
                      )
                      : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          DarkInkCard(
                            padding: const EdgeInsets.all(20),
                            borderRadius: 24,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Total Langganan / Bulan',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.65,
                                          ),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          currency.format(totalMonthly),
                                          maxLines: 1,
                                          softWrap: false,
                                          style: const TextStyle(
                                            color: AppTheme.white,
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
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
                                      fontSize: 11,
                                      fontFeatures: AppTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          ...subs.map(
                            (sub) =>
                                _buildSubItem(sub, currency, expenseProvider),
                          ),
                        ],
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubItem(
    SubscriptionInfo sub,
    NumberFormat currency,
    ExpenseProvider provider,
  ) {
    final style = Constants.getCategoryStyle(sub.category);
    final color = style.color;
    final icon = style.icon;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 20,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: FaIcon(icon, color: color, size: 16)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sub.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.deepInk,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'Tgl ${sub.dayOfMonth} · ${sub.category}${sub.isAutoDetected ? ' · Otomatis' : ''}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            currency.format(sub.amount),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: AppTheme.deepInk,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: sub.isActive,
            onChanged: (v) async {
              try {
                await provider.toggleSubscription(sub, v);
              } catch (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(mapTransactionError(error))),
                  );
                }
              }
            },
            activeThumbColor: AppTheme.white,
            activeTrackColor: AppTheme.electricCobalt,
          ),
        ],
      ),
    );
  }
}
