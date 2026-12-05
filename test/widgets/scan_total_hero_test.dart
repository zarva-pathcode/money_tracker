import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/scan/widgets/scan_total_hero.dart';

void main() {
  testWidgets('edit total 12.500 terbaca 12.500 bukan 12', (tester) async {
    double? edited;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ScanTotalHero(
              detectedTotal: 12500,
              merchant: null,
              hasError: false,
              hasText: true,
              onAmountEdited: (value) => edited = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '12.500');
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();

    expect(edited, 12500);
  });
}
