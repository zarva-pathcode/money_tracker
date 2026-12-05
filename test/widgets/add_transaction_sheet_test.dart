import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/shell/widgets/add_transaction_sheet.dart';

class _Host extends StatelessWidget {
  const _Host({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder:
            (context) => Center(
              child: ElevatedButton(
                onPressed:
                    () => showAddTransactionSheet(
                      context: context,
                      onSelectExpense: () {},
                      onSelectIncome: () {},
                      onScanReceipt: onScan,
                      onManageSubscription: () {},
                    ),
                child: const Text('BUKA_SHEET'),
              ),
            ),
      ),
    );
  }
}

void main() {
  testWidgets('Scan Struk menutup sheet tanpa mem-pop route host', (
    tester,
  ) async {
    var scanTapped = 0;
    await tester.pumpWidget(
      MaterialApp(home: _Host(onScan: () => scanTapped++)),
    );

    await tester.tap(find.text('BUKA_SHEET'));
    await tester.pumpAndSettle();
    expect(find.text('Scan Struk'), findsOneWidget);

    await tester.tap(find.text('Scan Struk'));
    await tester.pumpAndSettle();

    expect(scanTapped, 1);
    expect(find.text('BUKA_SHEET'), findsOneWidget);
    expect(find.text('Scan Struk'), findsNothing);
  });
}
