import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/ai/widgets/ai_quota_ring_badge.dart';
import 'package:money_tracker/themes/app_theme.dart';

void main() {
  group('AiQuotaVisualState.resolve', () {
    test('BYOK aktif memakai warna emerald dan progress penuh', () {
      final state = AiQuotaVisualState.resolve(
        isByok: true,
        remainingQuota: 0,
        quotaLimit: 20,
      );

      expect(state.tone, AiQuotaTone.byok);
      expect(state.progress, 1.0);
      expect(state.compactLabel, 'BYOK');
      expect(state.statusTitle, 'API Key Pribadi aktif');
      expect(state.accentColor, AppTheme.emeraldPositive);
    });

    test('standby saat remainingQuota null tidak mengarang angka', () {
      final state = AiQuotaVisualState.resolve(isByok: false);

      expect(state.tone, AiQuotaTone.standby);
      expect(state.progress, 1.0);
      expect(state.compactLabel, 'Siap');
      expect(state.statusTitle, 'Kuota AI harian siap dipakai');
    });

    test('kuota habis (0) memakai warna redDanger dan progress 0.0', () {
      final state = AiQuotaVisualState.resolve(
        isByok: false,
        remainingQuota: 0,
        quotaLimit: 20,
      );

      expect(state.tone, AiQuotaTone.exhausted);
      expect(state.progress, 0.0);
      expect(state.compactLabel, '0');
      expect(state.accentColor, AppTheme.redDanger);
    });

    test('kuota menipis (<= 25% atau <= 2) memakai warna amberWarning', () {
      final state = AiQuotaVisualState.resolve(
        isByok: false,
        remainingQuota: 2,
        quotaLimit: 20,
      );

      expect(state.tone, AiQuotaTone.warning);
      expect(state.progress, closeTo(0.1, 0.0001));
      expect(state.compactLabel, '2/20');
      expect(state.accentColor, AppTheme.amberWarning);
    });

    test('kuota normal (> 25% dan > 2) memakai warna electricCobalt', () {
      final state = AiQuotaVisualState.resolve(
        isByok: false,
        remainingQuota: 14,
        quotaLimit: 20,
      );

      expect(state.tone, AiQuotaTone.normal);
      expect(state.progress, closeTo(0.7, 0.0001));
      expect(state.compactLabel, '14/20');
      expect(state.accentColor, AppTheme.electricCobalt);
    });

    test('chaos: remaining > limit, limit <= 0, dan referenceMax 0 tetap finite [0, 1]', () {
      final overflowRemaining = AiQuotaVisualState.resolve(
        isByok: false,
        remainingQuota: 45,
        quotaLimit: 20,
      );
      expect(overflowRemaining.progress, 1.0);
      expect(overflowRemaining.progress.isFinite, isTrue);

      final zeroLimit = AiQuotaVisualState.resolve(
        isByok: false,
        remainingQuota: 5,
        quotaLimit: 0,
      );
      expect(zeroLimit.progress.isFinite, isTrue);
      expect(zeroLimit.progress, greaterThan(0));
      expect(zeroLimit.progress, lessThanOrEqualTo(1.0));
      expect(zeroLimit.compactLabel, '5');

      final negativeAll = AiQuotaVisualState.resolve(
        isByok: false,
        remainingQuota: 5,
        quotaLimit: -10,
        referenceMax: 0,
      );
      expect(negativeAll.progress.isFinite, isTrue);
      expect(negativeAll.progress, greaterThan(0));
      expect(negativeAll.progress, lessThanOrEqualTo(1.0));
    });
  });

  group('AiQuotaRingBadge widget', () {
    testWidgets('ketuk badge membuka bottom sheet dengan grafik linear bar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: AiQuotaRingBadge(
                key: Key('ai_mode_status'),
                isByok: false,
                remainingQuota: 8,
                quotaLimit: 20,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('8/20'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ai_mode_status')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ai_quota_linear_bar')), findsOneWidget);
      expect(find.byKey(const Key('ai_quota_sheet_title')), findsOneWidget);
      expect(find.text('Sisa kuota hari ini: 8 dari 20'), findsOneWidget);
    });
  });
}
