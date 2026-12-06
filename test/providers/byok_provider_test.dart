import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/services/byok_storage_service.dart';

class _MemoryStore implements SecureKeyValueStore {
  final Map<String, String> values = <String, String>{};
  bool throwOnWrite = false;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (throwOnWrite) throw StateError('write gagal');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  group('ByokProvider', () {
    test('load mengambil konfigurasi dari secure storage', () async {
      final store = _MemoryStore();
      store.values['byok_provider'] = 'gemini';
      store.values['byok_api_key'] = 'kunci';
      final provider = ByokProvider(
        storage: ByokStorageService(store: store),
        verifier:
            (_) async =>
                const ByokVerifyResult(valid: true, message: 'Kunci valid'),
      );

      await provider.load();

      expect(provider.isLoading, isFalse);
      expect(provider.config.provider, ByokProviderType.gemini);
      expect(provider.config.isActive, isTrue);
    });

    test('save menyimpan ke storage dan memperbarui state', () async {
      final store = _MemoryStore();
      final provider = ByokProvider(
        storage: ByokStorageService(store: store),
        verifier:
            (_) async =>
                const ByokVerifyResult(valid: true, message: 'Kunci valid'),
      );
      await provider.load();

      final saved = await provider.save(
        const ByokConfig(
          provider: ByokProviderType.openrouter,
          apiKey: 'kunci-baru',
          customModel: 'openai/gpt-4o-mini',
        ),
      );

      expect(saved, isTrue);
      expect(provider.config.provider, ByokProviderType.openrouter);
      expect(store.values['byok_api_key'], 'kunci-baru');
      expect(provider.errorMessage, isNull);
    });

    test('kegagalan tulis tidak mengubah konfigurasi aktif', () async {
      final store = _MemoryStore();
      final provider = ByokProvider(
        storage: ByokStorageService(store: store),
        verifier:
            (_) async =>
                const ByokVerifyResult(valid: true, message: 'Kunci valid'),
      );
      await provider.load();
      await provider.save(
        const ByokConfig(
          provider: ByokProviderType.gemini,
          apiKey: 'kunci-lama',
        ),
      );
      store.throwOnWrite = true;

      final saved = await provider.save(
        const ByokConfig(
          provider: ByokProviderType.openrouter,
          apiKey: 'kunci-baru',
        ),
      );

      expect(saved, isFalse);
      expect(provider.config.provider, ByokProviderType.gemini);
      expect(provider.config.apiKey, 'kunci-lama');
      expect(provider.errorMessage, isNotNull);
    });

    test('clear menghapus kunci dan kembali ke default', () async {
      final store = _MemoryStore();
      final provider = ByokProvider(
        storage: ByokStorageService(store: store),
        verifier:
            (_) async =>
                const ByokVerifyResult(valid: true, message: 'Kunci valid'),
      );
      await provider.load();
      await provider.save(
        const ByokConfig(provider: ByokProviderType.gemini, apiKey: 'kunci'),
      );

      final cleared = await provider.clear();

      expect(cleared, isTrue);
      expect(provider.config, ByokConfig.none);
      expect(store.values, isEmpty);
    });

    test('verify meneruskan konfigurasi dan menyimpan hasil', () async {
      ByokConfig? received;
      final provider = ByokProvider(
        storage: ByokStorageService(store: _MemoryStore()),
        verifier: (config) async {
          received = config;
          return const ByokVerifyResult(
            valid: false,
            message: 'Kunci ditolak',
            provider: 'gemini',
          );
        },
      );
      await provider.load();

      await provider.verify(
        const ByokConfig(provider: ByokProviderType.gemini, apiKey: 'kunci'),
      );

      expect(received?.apiKey, 'kunci');
      expect(provider.verifyResult?.valid, isFalse);
      expect(provider.verifyResult?.message, 'Kunci ditolak');
      expect(provider.isVerifying, isFalse);
    });
  });
}
