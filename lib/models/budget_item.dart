import 'package:hive/hive.dart';

part 'budget_item.g.dart';

@HiveType(typeId: 2)
class BudgetItem extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String category;

  @HiveField(2)
  final double limitAmount;

  @HiveField(3, defaultValue: 80.0)
  final double threshold;

  @HiveField(4, defaultValue: 'monthly')
  final String granularity; // 'daily', 'weekly', 'monthly'

  BudgetItem({
    required this.id,
    required this.category,
    required this.limitAmount,
    this.threshold = 80.0,
    this.granularity = 'monthly',
  }) : assert(threshold >= 50 && threshold <= 100, 'threshold must be 50-100');

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'limitAmount': limitAmount,
      'threshold': threshold,
      'granularity': granularity,
    };
  }

  static BudgetItem fromMap(Map<String, dynamic> map) {
    double toDouble(dynamic v, [double fallback = 0.0]) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    final threshold = toDouble(map['threshold'], 80.0).clamp(50.0, 100.0);
    final rawGran = (map['granularity'] ?? 'monthly').toString();
    final granularity =
        const {'daily', 'weekly', 'monthly'}.contains(rawGran)
            ? rawGran
            : 'monthly';

    return BudgetItem(
      id: map['id'].toString(),
      category: (map['category'] ?? '').toString(),
      limitAmount: toDouble(map['limitAmount']).clamp(0.0, double.infinity),
      threshold: threshold,
      granularity: granularity,
    );
  }
}
