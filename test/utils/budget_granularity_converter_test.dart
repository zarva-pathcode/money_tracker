import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/budget_granularity_converter.dart';

void main() {
  test('weekly Rp 100.000 bolak-balik tidak menggeser limit bulanan', () {
    final monthly = BudgetGranularityConverter.toMonthlyLimit(
      100000,
      BudgetGranularity.weekly,
    );
    expect(monthly, 428571);

    final display = BudgetGranularityConverter.fromMonthlyLimit(
      monthly,
      BudgetGranularity.weekly,
    );
    expect(display, 100000);
  });

  test('lima siklus buka-simpan weekly dan daily tidak menghasilkan drift', () {
    for (final granularity in [
      BudgetGranularity.weekly,
      BudgetGranularity.daily,
    ]) {
      var monthly = BudgetGranularityConverter.toMonthlyLimit(
        100000,
        granularity,
      );

      for (var cycle = 0; cycle < 5; cycle++) {
        final display = BudgetGranularityConverter.fromMonthlyLimit(
          monthly,
          granularity,
        );
        expect(display, 100000, reason: 'siklus ${cycle + 1} $granularity');

        final resolved = BudgetGranularityConverter.resolveMonthlyLimit(
          inputAmount: display,
          granularity: granularity,
          originalMonthlyLimit: monthly,
          originalDisplayAmount: display,
          originalGranularity: granularity,
        );
        expect(resolved, monthly);
        monthly = resolved;
      }
    }
  });

  test('data legacy weekly tidak bergeser saat disimpan tanpa perubahan', () {
    const legacyMonthly = 428570.0;
    final display = BudgetGranularityConverter.fromMonthlyLimit(
      legacyMonthly,
      BudgetGranularity.weekly,
    );

    final resolved = BudgetGranularityConverter.resolveMonthlyLimit(
      inputAmount: display,
      granularity: BudgetGranularity.weekly,
      originalMonthlyLimit: legacyMonthly,
      originalDisplayAmount: display,
      originalGranularity: BudgetGranularity.weekly,
    );

    expect(resolved, legacyMonthly);
  });

  test('nominal yang benar-benar berubah tetap dikonversi ulang', () {
    final resolved = BudgetGranularityConverter.resolveMonthlyLimit(
      inputAmount: 150000,
      granularity: BudgetGranularity.weekly,
      originalMonthlyLimit: 428571,
      originalDisplayAmount: 100000,
      originalGranularity: BudgetGranularity.weekly,
    );

    expect(
      resolved,
      BudgetGranularityConverter.toMonthlyLimit(
        150000,
        BudgetGranularity.weekly,
      ),
    );
  });
}
