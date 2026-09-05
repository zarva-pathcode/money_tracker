import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Bottom sheet "Tambah Transaksi": 4 kartu pilihan full-width
/// (Pengeluaran / Pemasukan / Scan Struk / Langganan Rutin).
///
/// Sheet menutup dirinya sendiri sebelum memanggil callback, kecuali
/// [onScanReceipt] — callback scan menutup sheet sendiri via
/// State.context MainScreen (agar Navigator.push selalu jalan).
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
      // Tutup sheet dulu, baru jalankan aksi agar context push tetap valid.
      void dismissThen(VoidCallback action) {
        Navigator.pop(sheetContext);
        action();
      }

      return Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        decoration: const BoxDecoration(
          color: Color(0xFFF7F8FA),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tambah Transaksi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pilih jenis pencatatan yang ingin kamu buat',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            const SizedBox(height: 16),
            ...[
              _TransactionOption(
                icon: FontAwesomeIcons.arrowUp,
                label: 'Pengeluaran',
                subtitle: 'Catat belanja, jajan, atau tagihan harian',
                color: Colors.red[700]!,
                onTap: () => dismissThen(onSelectExpense),
              ),
              _TransactionOption(
                icon: FontAwesomeIcons.arrowDown,
                label: 'Pemasukan',
                subtitle: 'Catat gaji, bonus, atau transfer masuk',
                color: Colors.green[700]!,
                onTap: () => dismissThen(onSelectIncome),
              ),
              _TransactionOption(
                icon: FontAwesomeIcons.receipt,
                label: 'Scan Struk Belanja',
                subtitle: 'Ekstrak total langsung dari foto nota',
                color: Colors.blue[700]!,
                badge: 'Otomatis',
                onTap: onScanReceipt,
              ),
              _TransactionOption(
                icon: FontAwesomeIcons.repeat,
                label: 'Langganan Rutin',
                subtitle: 'Kelola pengeluaran berulang tiap bulan',
                color: Colors.indigo[400]!,
                onTap: () => dismissThen(onManageSubscription),
              ),
            ].animate(interval: 60.ms).fadeIn(duration: 300.ms, curve: Curves.easeOut).slideY(
                  begin: 0.15,
                  end: 0,
                  duration: 300.ms,
                  curve: Curves.easeOutQuad,
                ),
          ],
        ),
      );
    },
  );
}

/// Kartu pilihan full-width: ikon tint + judul + subtitle + chevron.
class _TransactionOption extends StatelessWidget {
  final FaIconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final String? badge;

  const _TransactionOption({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey[100]!),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Center(child: FaIcon(icon, color: color, size: 20)),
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
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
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
                                color: color.withValues(alpha: 0.12),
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
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey[400],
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
