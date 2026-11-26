import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Bottom sheet "Tambah Transaksi" bergaya Frosted Glass:
/// 4 kartu pilihan full-width + banner tips tahan FAB untuk suara.
Future<void> showAddTransactionSheet({
  required BuildContext context,
  required VoidCallback onSelectExpense,
  required VoidCallback onSelectIncome,
  required VoidCallback onScanReceipt,
  required VoidCallback onManageSubscription,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      void dismissThen(VoidCallback action) {
        Navigator.pop(sheetContext);
        action();
      }

      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            decoration: BoxDecoration(
              color: AppTheme.scaffoldBg.withValues(alpha: 0.94),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.95),
                width: 1.2,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppTheme.mutedText.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Tambah Transaksi',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepInk,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih jenis pencatatan yang ingin kamu buat',
                  style: TextStyle(fontSize: 12, color: AppTheme.slateText),
                ),
                const SizedBox(height: 16),
                ...[
                  _TransactionOption(
                    icon: FontAwesomeIcons.arrowUp,
                    label: 'Pengeluaran',
                    subtitle: 'Catat belanja, jajan, atau tagihan harian',
                    color: AppTheme.redDanger,
                    bgTint: AppTheme.redTint,
                    onTap: () => dismissThen(onSelectExpense),
                  ),
                  _TransactionOption(
                    icon: FontAwesomeIcons.arrowDown,
                    label: 'Pemasukan',
                    subtitle: 'Catat gaji, bonus, atau transfer masuk',
                    color: AppTheme.emeraldPositive,
                    bgTint: AppTheme.emeraldTint,
                    onTap: () => dismissThen(onSelectIncome),
                  ),
                  _TransactionOption(
                    icon: FontAwesomeIcons.receipt,
                    label: 'Scan Struk Belanja',
                    subtitle: 'Ekstrak total langsung dari foto nota',
                    color: AppTheme.electricCobalt,
                    bgTint: AppTheme.cobaltTint,
                    badge: 'Otomatis',
                    onTap: onScanReceipt,
                  ),
                  _TransactionOption(
                    icon: FontAwesomeIcons.repeat,
                    label: 'Langganan Rutin',
                    subtitle: 'Kelola pengeluaran berulang tiap bulan',
                    color: AppTheme.deepInk,
                    bgTint: AppTheme.meshLavender,
                    onTap: () => dismissThen(onManageSubscription),
                  ),
                ]
                    .animate(interval: 55.ms)
                    .fadeIn(duration: 280.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: 0.12,
                      end: 0,
                      duration: 280.ms,
                      curve: Curves.easeOutQuad,
                    ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cobaltTint,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.electricCobalt.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.mic_rounded,
                        size: 16,
                        color: AppTheme.electricCobalt,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tips: Tahan tombol + kapan saja untuk catat lewat suara',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.slateText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _TransactionOption extends StatelessWidget {
  final FaIconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final Color bgTint;
  final VoidCallback onTap;
  final String? badge;

  const _TransactionOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.bgTint,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTheme.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.white),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: bgTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(child: FaIcon(icon, color: color, size: 18)),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.deepInk,
                              ),
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: bgTint,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                badge!,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.mutedText,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
