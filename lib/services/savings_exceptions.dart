/// Domain error untuk operasi tabungan yang menyentuh uang.
///
/// Tipe ini sengaja tidak bergantung pada Flutter/UI agar bisa diuji murni
/// dan dipetakan ke pesan pengguna di layer presentasi.
sealed class SavingsException implements Exception {
  final String message;

  const SavingsException(this.message);

  @override
  String toString() => message;
}

class InvalidAmountException extends SavingsException {
  final String? reason;

  const InvalidAmountException([this.reason])
    : super(reason ?? 'Nominal tidak valid');

  @override
  String toString() => reason ?? super.message;
}

class PlanNotFoundException extends SavingsException {
  final String planId;

  const PlanNotFoundException(this.planId)
    : super('Target tabungan tidak ditemukan');

  @override
  String toString() => 'Target tabungan "$planId" tidak ditemukan';
}

class InsufficientSavingsException extends SavingsException {
  final String planTitle;
  final double available;
  final double requested;

  const InsufficientSavingsException({
    required this.planTitle,
    required this.available,
    required this.requested,
  }) : super('Saldo tabungan tidak mencukupi');

  @override
  String toString() =>
      'Saldo tabungan "$planTitle" tidak mencukupi: '
      'tersedia $available, diminta $requested';
}

class InsufficientCashException extends SavingsException {
  final double shortfall;

  const InsufficientCashException({required this.shortfall})
    : super('Kas dompet tidak mencukupi');

  @override
  String toString() => 'Kas dompet kurang $shortfall';
}

class InvalidSavingsTransactionException extends SavingsException {
  const InvalidSavingsTransactionException(super.message);
}
