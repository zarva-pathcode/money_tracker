import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:hive/hive.dart';
import '../utils/constants.dart';

part 'plan_item.g.dart';

@HiveType(typeId: 1)
class PlanItem extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  double targetAmount;

  @HiveField(3)
  double currentAmount;

  @HiveField(4)
  int colorValue;

  @HiveField(5)
  int iconCodePoint;

  @HiveField(6)
  DateTime? targetDate;

  @HiveField(7, defaultValue: false)
  bool isArchived;

  PlanItem({
    required this.id,
    required this.title,
    required this.targetAmount,
    this.currentAmount = 0.0,
    required this.colorValue,
    required this.iconCodePoint,
    this.targetDate,
    this.isArchived = false,
  });

  /// Menyalin plan dengan sebagian field diganti.
  ///
  /// Wajib dipakai setiap kali mengubah nominal, supaya [targetDate] dan
  /// [isArchived] tidak ikut hilang.
  PlanItem copyWith({
    String? id,
    String? title,
    double? targetAmount,
    double? currentAmount,
    int? colorValue,
    int? iconCodePoint,
    DateTime? targetDate,
    bool? isArchived,
  }) {
    return PlanItem(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      targetDate: targetDate ?? this.targetDate,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  // Helper getters
  double get progressPercentage {
    if (targetAmount == 0) return 0;
    return (currentAmount / targetAmount).clamp(0.0, 1.0);
  }

  bool get isCompleted => progressPercentage >= 1.0;

  int? get daysRemaining {
    final td = targetDate;
    if (td == null) return null;
    final diff = td.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 0;
  }

  double? get monthlyRecommendation {
    final td = targetDate;
    if (td == null || currentAmount >= targetAmount) return null;
    final now = DateTime.now();
    final monthsLeft = (td.year - now.year) * 12 + (td.month - now.month);
    if (monthsLeft <= 0) return null;
    return ((targetAmount - currentAmount) / monthsLeft).clamp(
      0.0,
      double.infinity,
    );
  }

  Color get color => Color(colorValue);
  FaIconData get icon => Constants.getPlanIcon(iconCodePoint);

  Map<String, dynamic> toMap() {
    final td = targetDate;
    return {
      'id': id,
      'title': title,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'colorValue': colorValue,
      'iconCodePoint': iconCodePoint,
      if (td != null) 'targetDate': td.toIso8601String(),
      'isArchived': isArchived,
    };
  }

  static PlanItem fromMap(Map<String, dynamic> map) {
    double toDouble(dynamic v, [double fallback = 0.0]) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    int toInt(dynamic v, [int fallback = 0]) {
      if (v == null) return fallback;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString()) ?? fallback;
    }

    return PlanItem(
      id: map['id'].toString(),
      title: (map['title'] ?? '').toString(),
      targetAmount: toDouble(map['targetAmount']),
      currentAmount: toDouble(map['currentAmount'], 0.0),
      colorValue: toInt(map['colorValue']),
      iconCodePoint: toInt(map['iconCodePoint']),
      targetDate:
          map['targetDate'] != null
              ? DateTime.parse(map['targetDate'].toString())
              : null,
      isArchived:
          map['isArchived'] == true ||
          (map['isArchived']?.toString() == 'true'),
    );
  }
}
