import 'package:flutter/material.dart';
import 'package:money_tracker/themes/app_theme.dart';

/// Menanyakan apakah pembayaran langganan juga dicatat sebagai pengeluaran.
///
/// `true` = catat pengeluaran, `false` = hanya tandai langganan,
/// `null` = batal.
Future<bool?> showSubscriptionPaymentDialog(BuildContext context) {
  var recordExpense = true;
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Tandai sudah dibayar'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Perbarui tanggal tagihan berikutnya?',
                  style: TextStyle(color: AppTheme.slateText, fontSize: 13),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  key: const Key('subscription_payment_checkbox'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: recordExpense,
                  onChanged: (value) {
                    setState(() => recordExpense = value ?? false);
                  },
                  title: const Text(
                    'Catat juga sebagai pengeluaran',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                key: const Key('subscription_payment_cancel'),
                onPressed: () => Navigator.pop(dialogContext, null),
                child: const Text('Batal'),
              ),
              TextButton(
                key: const Key('subscription_payment_confirm'),
                onPressed: () => Navigator.pop(dialogContext, recordExpense),
                child: const Text('Tandai'),
              ),
            ],
          );
        },
      );
    },
  );
}
