import 'package:uuid/uuid.dart';

import 'hive_service.dart';

/// Identitas perangkat stabil untuk header `X-Device-Id`.
///
/// ID dibuat sekali (UUID v4), disimpan di box settings Hive, lalu dipakai
/// ulang. Worker mensyaratkan panjang 8-128 karakter.
class DeviceIdentityService {
  static const String settingKey = 'ai_device_id';

  final HiveService hiveService;
  final Uuid _uuid;

  String? _cached;
  Future<String>? _pending;

  DeviceIdentityService({required this.hiveService, Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  Future<String> getOrCreate() {
    final cached = _cached;
    if (cached != null) return Future<String>.value(cached);
    return _pending ??= _resolve();
  }

  Future<String> _resolve() async {
    try {
      final existing = hiveService.getSetting<String>(settingKey, '');
      if (_isValid(existing)) {
        _cached = existing;
        return existing;
      }

      final generated = _uuid.v4();
      await hiveService.setSetting<String>(settingKey, generated);
      _cached = generated;
      return generated;
    } catch (_) {
      _pending = null;
      rethrow;
    }
  }

  static bool _isValid(String value) {
    final length = value.trim().length;
    return length >= 8 && length <= 128;
  }
}
