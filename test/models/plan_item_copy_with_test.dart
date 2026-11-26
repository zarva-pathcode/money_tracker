import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/plan_item.dart';

void main() {
  PlanItem buildPlan({DateTime? targetDate, bool isArchived = false}) {
    return PlanItem(
      id: 'plan-1',
      title: 'Motor',
      targetAmount: 10000000,
      currentAmount: 2500000,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
      targetDate: targetDate,
      isArchived: isArchived,
    );
  }

  group('PlanItem.copyWith', () {
    test('mempertahankan targetDate saat currentAmount berubah', () {
      final plan = buildPlan(targetDate: DateTime(2027, 1, 31));

      final updated = plan.copyWith(currentAmount: 3000000);

      expect(updated.currentAmount, 3000000);
      expect(updated.targetDate, DateTime(2027, 1, 31));
    });

    test('mempertahankan isArchived saat currentAmount berubah', () {
      final plan = buildPlan(isArchived: true);

      final updated = plan.copyWith(currentAmount: 3000000);

      expect(updated.isArchived, isTrue);
    });

    test('mempertahankan colorValue dan iconCodePoint', () {
      final plan = buildPlan();

      final updated = plan.copyWith(currentAmount: 3000000);

      expect(updated.colorValue, plan.colorValue);
      expect(updated.iconCodePoint, plan.iconCodePoint);
    });

    test('targetDate null tetap null setelah copyWith', () {
      final plan = buildPlan();

      final updated = plan.copyWith(currentAmount: 3000000);

      expect(updated.targetDate, isNull);
    });

    test('tanpa argumen mengembalikan nilai yang sama', () {
      final plan = buildPlan(targetDate: DateTime(2027, 1, 31));

      final copy = plan.copyWith();

      expect(copy.id, plan.id);
      expect(copy.title, plan.title);
      expect(copy.targetAmount, plan.targetAmount);
      expect(copy.currentAmount, plan.currentAmount);
      expect(copy.targetDate, plan.targetDate);
    });
  });
}
