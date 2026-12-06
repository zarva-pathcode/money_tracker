import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/settings/widgets/subscription_form_sheet.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/themes/app_theme.dart';

Widget _buildForm({
  Subscription? initial,
  Future<void> Function(Subscription)? onSubmit,
  double textScaler = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Builder(
      builder:
          (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScaler)),
            child: Scaffold(
              body: SubscriptionFormSheet(
                initial: initial,
                onSubmit: onSubmit ?? (_) async {},
              ),
            ),
          ),
    ),
  );
}

void main() {
  testWidgets('form menolak nominal kosong', (tester) async {
    await tester.pumpWidget(_buildForm());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('subscription_form_title')),
      'Netflix',
    );
    await tester.ensureVisible(find.byKey(const Key('subscription_form_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription_form_save')));
    await tester.pumpAndSettle();

    expect(find.text('Nominal harus lebih dari 0'), findsOneWidget);
  });

  testWidgets('form mengirim langganan bulanan yang valid', (tester) async {
    Subscription? submitted;
    await tester.pumpWidget(
      _buildForm(onSubmit: (sub) async => submitted = sub),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('subscription_form_title')),
      'Spotify',
    );
    await tester.enterText(
      find.byKey(const Key('subscription_form_amount')),
      '86900',
    );
    await tester.ensureVisible(find.byKey(const Key('subscription_form_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription_form_save')));
    await tester.pumpAndSettle();

    expect(submitted, isNotNull);
    expect(submitted!.title, 'Spotify');
    expect(submitted!.amount, 86900);
    expect(submitted!.frequency, SubscriptionFrequency.monthly);
    expect(submitted!.isConfirmed, isTrue);
    expect(submitted!.reminderEnabled, isTrue);
  });

  testWidgets('edit tanpa ubah tanggal mempertahankan anchor 31', (
    tester,
  ) async {
    Subscription? submitted;
    final initial = Subscription(
      key: 'hosting',
      title: 'Hosting',
      category: 'Lainnya',
      amount: 150000,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: DateTime(2026, 2, 28),
      anchorDay: 31,
      anchorMonth: 1,
    );
    await tester.pumpWidget(
      _buildForm(initial: initial, onSubmit: (sub) async => submitted = sub),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('subscription_form_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscription_form_save')));
    await tester.pumpAndSettle();

    expect(submitted, isNotNull);
    expect(submitted!.anchorDay, 31);
    expect(submitted!.nextDueDate, DateTime(2026, 2, 28));
  });

  testWidgets('form aman di 320px dan TextScaler 2.0', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildForm(textScaler: 2.0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('subscription_form_title')), findsOneWidget);
    expect(find.byKey(const Key('subscription_form_save')), findsOneWidget);
  });
}
