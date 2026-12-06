import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/utils/period_helper.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'setPeriodStartDay memicu sinkronisasi widget setelah Hive sukses',
    () async {
      final hive = FakeHiveService();
      var syncCount = 0;
      final provider = SettingsProvider(
        hiveService: hive,
        onPeriodStartDayChanged: () => syncCount++,
      );

      await provider.setPeriodStartDay(25);

      expect(provider.periodStartDay, 25);
      expect(syncCount, 1);
    },
  );

  test(
    'setPeriodStartDay tidak memicu sync jika penulisan Hive gagal',
    () async {
      final hive = FakeHiveService();
      var syncCount = 0;
      final provider = SettingsProvider(
        hiveService: hive,
        onPeriodStartDayChanged: () => syncCount++,
      );
      hive.failAfterWrites = 0;

      await expectLater(provider.setPeriodStartDay(25), throwsA(anything));
      expect(syncCount, 0);
    },
  );

  test('hasActiveNotification mencakup pengingat langganan', () async {
    final provider = SettingsProvider(
      hiveService: FakeHiveService(),
      hasActiveSubscriptionReminder: () => true,
    );

    expect(provider.hasActiveNotification, isTrue);
  });

  test('rentang periode per bulan payDay 25 adalah 25 Des–24 Jan', () {
    final start = PeriodHelper.getPeriodStartForMonth(25, 2026, 1);
    final end = PeriodHelper.getPeriodEndForMonth(25, 2026, 1);

    expect(start, DateTime(2025, 12, 25));
    expect(end, DateTime(2026, 1, 24));
    expect(
      PeriodHelper.formatPeriodRangeForMonth(25, 2026, 1),
      '25 Des - 24 Jan',
    );
  });
}
