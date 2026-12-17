import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/notification_service.dart';
import 'package:money_tracker/utils/plan_amount_validator.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  group('HiveService.getIntSetting toleran tipe', () {
    test('menerima double dan String numerik tanpa TypeError', () async {
      final hive = FakeHiveService();

      await hive.setSetting('double_day', 25.0);
      await hive.setSetting('string_day', '25');
      await hive.setSetting('invalid_day', 'bukan angka');
      await hive.setSetting('nan_day', double.nan);

      expect(hive.getIntSetting('double_day', defaultValue: 1), 25);
      expect(hive.getIntSetting('string_day', defaultValue: 1), 25);
      expect(hive.getIntSetting('invalid_day', defaultValue: 1), 1);
      expect(hive.getIntSetting('nan_day', defaultValue: 1), 1);
      expect(hive.getIntSetting('missing_day', defaultValue: 7), 7);
    });
  });

  group('Fallback offset notifikasi', () {
    test('offset setengah jam dipetakan ke IANA yang tepat', () {
      expect(
        NotificationService.resolveOffsetLocation(
          const Duration(hours: 5, minutes: 30),
        ),
        'Asia/Kolkata',
      );
      expect(
        NotificationService.resolveOffsetLocation(
          const Duration(hours: 9, minutes: 30),
        ),
        'Australia/Adelaide',
      );
      expect(
        NotificationService.resolveOffsetLocation(const Duration(hours: 7)),
        'Asia/Jakarta',
      );
    });
  });

  group('PlanAmountValidator', () {
    test('menolak saldo awal melebihi target', () {
      expect(
        PlanAmountValidator.validateInitialAmount(
          initialAmount: 1500000,
          targetAmount: 1000000,
        ),
        'Saldo awal tidak boleh melebihi target tabungan',
      );
    });

    test('menerima saldo awal sama dengan atau di bawah target', () {
      expect(
        PlanAmountValidator.validateInitialAmount(
          initialAmount: 1000000,
          targetAmount: 1000000,
        ),
        isNull,
      );
      expect(
        PlanAmountValidator.validateInitialAmount(
          initialAmount: 0,
          targetAmount: 1000000,
        ),
        isNull,
      );
    });

    test('menolak nominal di atas batas aman', () {
      final targetError = PlanAmountValidator.validateInitialAmount(
        initialAmount: 0,
        targetAmount: 1000000000000,
      );
      final balanceError = PlanAmountValidator.validateInitialAmount(
        initialAmount: 1000000000000,
        targetAmount: 1000000000000,
      );

      expect(targetError, contains('terlalu besar'));
      expect(balanceError, contains('terlalu besar'));
    });
  });
}
