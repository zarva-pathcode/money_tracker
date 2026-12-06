import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/services/byok_storage_service.dart';

class _MemoryStore implements SecureKeyValueStore {
  final Map<String, String> values = <String, String>{};
  bool throwOnRead = false;
  bool throwOnWrite = false;
  bool throwOnDelete = false;

  @override
  Future<String?> read(String key) async {
    if (throwOnRead) throw StateError('read gagal');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (throwOnWrite) throw StateError('write gagal');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (throwOnDelete) throw StateError('delete gagal');
    values.remove(key);
  }
}

void main() {
  group('ByokStorageService', () {
    test('save lalu load mengembalikan konfigurasi yang sama', () async {
      final store = _MemoryStore();
      final service = ByokStorageService(store: store);

      await service.save(
        const ByokConfig(
          provider: ByokProviderType.gemini,
          apiKey: '  kunci-rahasia  ',
          customModel: '  gemini-2.5-flash  ',
        ),
      );

      final loaded = await service.load();

      expect(loaded.provider, ByokProviderType.gemini);
      expect(loaded.apiKey, 'kunci-rahasia');
      expect(loaded.customModel, 'gemini-2.5-flash');
      expect(loaded.isActive, isTrue);
    });

    test('clear menghapus semua kunci BYOK', () async {
      final store = _MemoryStore();
      final service = ByokStorageService(store: store);
      await service.save(
        const ByokConfig(
          provider: ByokProviderType.openrouter,
          apiKey: 'kunci',
          customModel: 'openai/gpt-4o-mini',
        ),
      );

      await service.clear();

      expect(store.values, isEmpty);
      expect((await service.load()).provider, ByokProviderType.none);
    });

    test('save/load provider openai, deepseek, dan groq', () async {
      for (final provider in const [
        ByokProviderType.openai,
        ByokProviderType.deepseek,
        ByokProviderType.groq,
      ]) {
        final store = _MemoryStore();
        final service = ByokStorageService(store: store);

        await service.save(
          ByokConfig(
            provider: provider,
            apiKey: 'kunci-${provider.name}',
            customModel: 'model-${provider.name}',
          ),
        );

        final loaded = await service.load();
        expect(loaded.provider, provider);
        expect(loaded.apiKey, 'kunci-${provider.name}');
        expect(loaded.customModel, 'model-${provider.name}');
      }
    });

    test('provider tidak dikenal jatuh ke none', () async {
      final store = _MemoryStore();
      store.values['byok_provider'] = 'vendor-aneh';
      store.values['byok_api_key'] = 'kunci';

      final loaded = await ByokStorageService(store: store).load();

      expect(loaded.provider, ByokProviderType.none);
      expect(loaded.apiKey, isEmpty);
    });

    test('provider aktif tanpa API key dianggap none', () async {
      final store = _MemoryStore();
      store.values['byok_provider'] = 'gemini';
      store.values['byok_api_key'] = '   ';

      final loaded = await ByokStorageService(store: store).load();

      expect(loaded.provider, ByokProviderType.none);
    });

    test('kegagalan baca storage tidak melempar crash', () async {
      final store = _MemoryStore()..throwOnRead = true;

      final loaded = await ByokStorageService(store: store).load();

      expect(loaded.provider, ByokProviderType.none);
      expect(loaded.isActive, isFalse);
    });
  });
}
