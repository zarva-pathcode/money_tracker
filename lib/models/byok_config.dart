/// Provider kunci API pribadi (BYOK).
enum ByokProviderType { none, gemini, openrouter }

/// Konfigurasi BYOK yang aktif di perangkat.
///
/// [apiKey] hanya boleh disimpan di secure storage dan tidak pernah dicatat
/// ke log. [customModel] opsional; kosong berarti memakai model default
/// provider.
class ByokConfig {
  const ByokConfig({
    this.provider = ByokProviderType.none,
    this.apiKey = '',
    this.customModel = '',
  });

  static const ByokConfig none = ByokConfig();

  final ByokProviderType provider;
  final String apiKey;
  final String customModel;

  bool get isActive =>
      provider != ByokProviderType.none && apiKey.trim().isNotEmpty;

  /// Nama provider yang dikirim ke worker.
  String get wireName => provider.name;

  String get displayName {
    return switch (provider) {
      ByokProviderType.none => 'Default Aplikasi',
      ByokProviderType.gemini => 'Gemini Pribadi',
      ByokProviderType.openrouter => 'OpenRouter Pribadi',
    };
  }

  ByokConfig copyWith({
    ByokProviderType? provider,
    String? apiKey,
    String? customModel,
  }) {
    return ByokConfig(
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      customModel: customModel ?? this.customModel,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ByokConfig &&
        other.provider == provider &&
        other.apiKey == apiKey &&
        other.customModel == customModel;
  }

  @override
  int get hashCode => Object.hash(provider, apiKey, customModel);
}

/// Hasil verifikasi kunci pribadi lewat `POST /v1/byok/verify`.
class ByokVerifyResult {
  const ByokVerifyResult({
    required this.valid,
    required this.message,
    this.provider,
    this.model,
  });

  final bool valid;
  final String message;
  final String? provider;
  final String? model;
}
