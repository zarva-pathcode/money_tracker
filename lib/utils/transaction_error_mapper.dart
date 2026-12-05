import '../services/savings_exceptions.dart';
import 'formatters.dart';

/// Memetakan domain error transaksi/tabungan ke pesan bahasa Indonesia.
String mapTransactionError(Object error) {
  if (error is InsufficientSavingsException) {
    return 'Saldo tabungan "${error.planTitle}" tidak mencukupi. '
        'Tersedia ${Formatters.formatRupiah(error.available)}, '
        'dibutuhkan ${Formatters.formatRupiah(error.requested)}.';
  }
  if (error is InsufficientCashException) {
    return 'Kas dompet tidak mencukupi. '
        'Kekurangan ${Formatters.formatRupiah(error.shortfall)}.';
  }
  if (error is PlanNotFoundException) {
    return 'Target tabungan tidak ditemukan. Muat ulang data lalu coba lagi.';
  }
  if (error is InvalidSavingsTransactionException) {
    return error.message;
  }
  if (error is InvalidAmountException) {
    return 'Nominal tidak valid. Pastikan angka lebih dari 0.';
  }
  if (error is ArgumentError) {
    final message = error.message;
    if (message is String && message.trim().isNotEmpty) {
      return message;
    }
    return 'Data transaksi tidak valid.';
  }
  return 'Gagal menyimpan transaksi. Silakan coba lagi.';
}
