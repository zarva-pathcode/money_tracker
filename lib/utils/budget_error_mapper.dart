import '../services/budget_exceptions.dart';

String mapBudgetError(
  Object error, {
  String fallback = 'Gagal menyimpan anggaran. Silakan coba lagi.',
}) {
  if (error is DuplicateBudgetCategoryException) return error.message;
  return fallback;
}
