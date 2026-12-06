import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/providers/settings_provider.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  group('SettingsProvider — kontrol AI & kuota terpisah', () {
    test('ocrOfflineOnly default false dan tersimpan ke Hive', () async {
      final hive = FakeHiveService();
      final provider = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );

      expect(provider.ocrOfflineOnly, isFalse);

      await Future<void>.delayed(Duration.zero);
      var notified = 0;
      provider.addListener(() => notified++);
      await provider.setOcrOfflineOnly(true);

      expect(provider.ocrOfflineOnly, isTrue);
      expect(notified, 1);

      final reloaded = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );
      expect(reloaded.ocrOfflineOnly, isTrue);
    });

    test('kuota chat dan OCR tersimpan terpisah dan tidak saling menimpa', () async {
      final current = DateTime(2026, 12, 6, 10, 0);
      final hive = FakeHiveService();
      final provider = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
        clock: () => current,
      );

      await provider.recordChatQuota(9);
      await provider.recordOcrQuota(4);

      expect(provider.lastKnownChatQuota, 9);
      expect(provider.lastKnownOcrQuota, 4);

      await provider.recordChatQuota(8);
      expect(provider.lastKnownChatQuota, 8);
      expect(provider.lastKnownOcrQuota, 4);
    });

    test('kuota direset otomatis (null) saat berganti hari', () async {
      var current = DateTime(2026, 12, 6, 23, 50);
      final hive = FakeHiveService();
      final provider = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
        clock: () => current,
      );

      await provider.recordChatQuota(5);
      await provider.recordOcrQuota(2);
      expect(provider.lastKnownChatQuota, 5);
      expect(provider.lastKnownOcrQuota, 2);

      current = current.add(const Duration(minutes: 20));
      expect(provider.lastKnownChatQuota, isNull);
      expect(provider.lastKnownOcrQuota, isNull);
    });

    test('nilai negatif diabaikan dan kegagalan tulis Hive tidak melempar crash', () async {
      final hive = FakeHiveService();
      final provider = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );

      await provider.recordChatQuota(-1);
      await provider.recordOcrQuota(-5);
      expect(provider.lastKnownChatQuota, isNull);
      expect(provider.lastKnownOcrQuota, isNull);

      hive.failAfterWrites = 0;
      await provider.recordChatQuota(3);
      await provider.recordOcrQuota(1);
      expect(provider.lastKnownChatQuota, isNull);
      expect(provider.lastKnownOcrQuota, isNull);
    });

    test('quotaLimit valid tersimpan, nilai tak valid diabaikan, dan peak harian adaptif', () async {
      var current = DateTime(2026, 12, 6, 11, 0);
      final hive = FakeHiveService();
      final provider = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
        clock: () => current,
      );

      expect(provider.chatQuotaReferenceMax, isNull);

      await provider.recordChatQuota(28);
      expect(provider.lastKnownChatQuotaLimit, isNull);
      expect(provider.chatQuotaReferenceMax, 29);

      await provider.recordChatQuota(8, quotaLimit: 0);
      expect(provider.lastKnownChatQuotaLimit, isNull);

      await provider.recordChatQuota(8, quotaLimit: 20);
      expect(provider.lastKnownChatQuotaLimit, 20);
      expect(provider.chatQuotaReferenceMax, 20);

      current = current.add(const Duration(days: 1));
      expect(provider.lastKnownChatQuota, isNull);
      expect(provider.lastKnownChatQuotaLimit, isNull);
      expect(provider.chatQuotaReferenceMax, isNull);
    });
  });
}
