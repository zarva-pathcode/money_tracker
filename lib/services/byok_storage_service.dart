import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/byok_config.dart';

/// Abstraksi penyimpanan aman agar mudah diuji tanpa platform channel.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Implementasi produksi di atas Android Keystore / iOS Keychain.
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore([
    this._storage = const FlutterSecureStorage(),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Menyimpan konfigurasi BYOK hanya di secure storage.
///
/// Kegagalan baca tidak boleh membuat aplikasi crash: konfigurasi jatuh ke
/// [ByokConfig.none]. Kegagalan tulis/delete dilempar agar pemanggil bisa
/// menampilkan pesan yang jujur kepada pengguna.
class ByokStorageService {
  static const String providerKey = 'byok_provider';
  static const String apiKeyKey = 'byok_api_key';
  static const String customModelKey = 'byok_custom_model';

  final SecureKeyValueStore _store;

  ByokStorageService({SecureKeyValueStore? store})
    : _store = store ?? const FlutterSecureKeyValueStore();

  Future<ByokConfig> load() async {
    try {
      final providerRaw = (await _store.read(providerKey))?.trim() ?? '';
      final apiKey = (await _store.read(apiKeyKey))?.trim() ?? '';
      final customModel = (await _store.read(customModelKey))?.trim() ?? '';
      final provider = _parseProvider(providerRaw);
      if (provider == ByokProviderType.none || apiKey.isEmpty) {
        return ByokConfig.none;
      }
      return ByokConfig(
        provider: provider,
        apiKey: apiKey,
        customModel: customModel,
      );
    } catch (_) {
      return ByokConfig.none;
    }
  }

  Future<void> save(ByokConfig config) async {
    if (!config.isActive) {
      await clear();
      return;
    }
    // Provider adalah penanda aktif. Hapus dulu agar kegagalan di tengah
    // penulisan tidak meninggalkan kombinasi provider lama + kunci baru.
    await _store.delete(providerKey);
    await _store.write(apiKeyKey, config.apiKey.trim());
    if (config.customModel.trim().isEmpty) {
      await _store.delete(customModelKey);
    } else {
      await _store.write(customModelKey, config.customModel.trim());
    }
    await _store.write(providerKey, config.provider.name);
  }

  Future<void> clear() async {
    // Hapus penanda aktif lebih dulu; sisa data tidak akan dibaca sebagai
    // konfigurasi aktif meski penghapusan berikutnya gagal.
    await _store.delete(providerKey);
    await _store.delete(apiKeyKey);
    await _store.delete(customModelKey);
  }

  static ByokProviderType _parseProvider(String raw) {
    return switch (raw) {
      'gemini' => ByokProviderType.gemini,
      'openrouter' => ByokProviderType.openrouter,
      _ => ByokProviderType.none,
    };
  }
}
