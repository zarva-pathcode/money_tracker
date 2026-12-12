import 'package:hive/hive.dart';

part 'expense.g.dart';

@HiveType(typeId: 0)
class Expense {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final DateTime date;

  @HiveField(4)
  final String category;

  @HiveField(5, defaultValue: 'expense')
  final String type;

  @HiveField(6)
  final String? planId;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.type = 'expense',
    this.planId,
  });

  /// Menyalin transaksi dengan sebagian field diganti.
  ///
  /// Wajib dipakai saat merapikan judul, supaya [planId] tidak ikut hilang.
  Expense copyWith({
    String? id,
    String? title,
    double? amount,
    DateTime? date,
    String? category,
    String? type,
    String? planId,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      category: category ?? this.category,
      type: type ?? this.type,
      planId: planId ?? this.planId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'category': category,
      'type': type,
      if (planId != null) 'planId': planId,
    };
  }

  static Expense fromMap(Map<String, dynamic> map) {
    // Tahan terhadap tipe num/String yang bercampur (file lama, hasil edit manual, atau CSV)
    final rawAmount = map['amount'];
    final double parsedAmount =
        rawAmount is num
            ? rawAmount.toDouble()
            : double.tryParse(rawAmount.toString()) ?? 0.0;

    return Expense(
      id: map['id'].toString(),
      title: (map['title'] ?? '').toString(),
      amount: parsedAmount,
      date: DateTime.parse(map['date'].toString()),
      category: (map['category'] ?? '').toString(),
      type: (map['type'] ?? 'expense').toString(),
      planId: map['planId']?.toString(),
    );
  }
}
