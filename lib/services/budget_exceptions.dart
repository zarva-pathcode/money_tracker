/// Pelanggaran aturan domain anggaran yang bisa dipetakan ke pesan UI.
class DuplicateBudgetCategoryException implements Exception {
  final String category;

  const DuplicateBudgetCategoryException(this.category);

  String get message =>
      'Anggaran untuk kategori "$category" sudah ada. '
      'Silakan edit anggaran yang sudah ada.';

  @override
  String toString() => message;
}
