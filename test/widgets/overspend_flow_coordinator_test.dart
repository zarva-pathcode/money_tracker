import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/shared/widgets/overspend_flow_coordinator.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  PlanItem makePlan(String id, String title, double current) {
    return PlanItem(
      id: id,
      title: title,
      currentAmount: current,
      targetAmount: 1000000,
      colorValue: 0xFF2196F3,
      iconCodePoint: 0xe800,
    );
  }

  ShortfallEvaluation evaluation({
    required ShortfallStatus status,
    required double shortfall,
    double currentCash = 0,
    double totalSavingsBalance = 0,
  }) {
    return ShortfallEvaluation(
      status: status,
      currentCash: currentCash,
      cashNeeded: shortfall,
      shortfall: shortfall,
      projectedCashWithoutSavings: currentCash - shortfall,
      totalSavingsBalance: totalSavingsBalance,
      transactionDate: DateTime(2026, 12, 1),
    );
  }

  testWidgets('tanpa plan bersaldo meminta konfirmasi defisit eksplisit', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => ElevatedButton(
                  onPressed: () async {
                    result = await handleOverspendFlow(
                      context: context,
                      evaluation: evaluation(
                        status: ShortfallStatus.needsDeficitConfirmationOnly,
                        shortfall: 50000,
                      ),
                      plans: const [],
                      executeAllocations: (_) async {},
                    );
                  },
                  child: const Text('Buka'),
                ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi Saldo Minus'), findsOneWidget);
    expect(find.textContaining('Kas tersedia'), findsOneWidget);
    expect(find.textContaining('Kekurangan'), findsOneWidget);

    await tester.tap(find.text('Tetap Catat (Saldo Minus)'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
  });

  testWidgets('menutup dialog defisit membatalkan transaksi', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => ElevatedButton(
                  onPressed: () async {
                    result = await handleOverspendFlow(
                      context: context,
                      evaluation: evaluation(
                        status: ShortfallStatus.needsDeficitConfirmationOnly,
                        shortfall: 50000,
                      ),
                      plans: const [],
                      executeAllocations: (_) async {},
                    );
                  },
                  child: const Text('Buka'),
                ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(result, isFalse);
  });

  testWidgets('alokasi parsial mengeksekusi callback dan tetap lanjut', (
    tester,
  ) async {
    bool? result;
    Map<String, double>? allocations;
    final plan = makePlan('p1', 'Dana Darurat', 100000);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => ElevatedButton(
                  onPressed: () async {
                    result = await handleOverspendFlow(
                      context: context,
                      evaluation: evaluation(
                        status:
                            ShortfallStatus.needsSavingsOrDeficitConfirmation,
                        shortfall: 500000,
                        totalSavingsBalance: 100000,
                      ),
                      plans: [plan],
                      executeAllocations: (value) async {
                        allocations = value;
                      },
                    );
                  },
                  child: const Text('Buka'),
                ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Tarik & Tetap Minus Rp 400.000'), findsOneWidget);
    await tester.tap(find.text('Tarik & Tetap Minus Rp 400.000'));
    await tester.pumpAndSettle();

    expect(result, isTrue);
    expect(allocations, {'p1': 100000.0});
  });

  testWidgets('kas cukup langsung lanjut tanpa UI', (tester) async {
    var called = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder:
                (context) => ElevatedButton(
                  onPressed: () async {
                    called = await handleOverspendFlow(
                      context: context,
                      evaluation: evaluation(
                        status: ShortfallStatus.sufficient,
                        shortfall: 0,
                      ),
                      plans: const [],
                      executeAllocations: (_) async {},
                    );
                  },
                  child: const Text('Buka'),
                ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(called, isTrue);
    expect(find.text('Konfirmasi Saldo Minus'), findsNothing);
  });
}
