import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/device_identity_service.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  group('DeviceIdentityService', () {
    test('membuat ID sekali lalu memakainya ulang', () async {
      final hive = FakeHiveService();
      final service = DeviceIdentityService(hiveService: hive);

      final first = await service.getOrCreate();
      final second = await service.getOrCreate();

      expect(first, second);
      expect(first.length, inInclusiveRange(8, 128));
      expect(hive.getSetting<String>('ai_device_id', ''), first);
    });

    test('memakai ID valid yang sudah tersimpan', () async {
      final hive = FakeHiveService();
      await hive.setSetting<String>('ai_device_id', 'existing-device-id');

      final id = await DeviceIdentityService(hiveService: hive).getOrCreate();

      expect(id, 'existing-device-id');
    });

    test('mengganti ID tersimpan yang terlalu pendek', () async {
      final hive = FakeHiveService();
      await hive.setSetting<String>('ai_device_id', 'short');

      final id = await DeviceIdentityService(hiveService: hive).getOrCreate();

      expect(id, isNot('short'));
      expect(id.length, inInclusiveRange(8, 128));
      expect(hive.getSetting<String>('ai_device_id', ''), id);
    });
  });
}
