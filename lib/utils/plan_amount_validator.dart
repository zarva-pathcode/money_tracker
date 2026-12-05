/// Validasi nominal pada form target tabungan.
class PlanAmountValidator {
  const PlanAmountValidator._();

  static String? validateInitialAmount({
    required double initialAmount,
    required double targetAmount,
  }) {
    if (!initialAmount.isFinite || initialAmount < 0) {
      return 'Saldo awal tidak valid';
    }
    if (!targetAmount.isFinite || targetAmount <= 0) {
      return 'Target tabungan harus lebih dari 0';
    }
    if (initialAmount > targetAmount) {
      return 'Saldo awal tidak boleh melebihi target tabungan';
    }
    return null;
  }
}
