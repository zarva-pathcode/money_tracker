/// Provider kunci API pribadi (BYOK).
enum ByokProviderType {
  none,
  gemini,
  openrouter,
  openai,
  deepseek,
  groq;

  String get displayName {
    return switch (this) {
      ByokProviderType.none => 'Default Aplikasi',
      ByokProviderType.gemini => 'Gemini Pribadi',
      ByokProviderType.openrouter => 'OpenRouter Pribadi',
      ByokProviderType.openai => 'OpenAI Pribadi',
      ByokProviderType.deepseek => 'DeepSeek Pribadi',
      ByokProviderType.groq => 'Groq Pribadi',
    };
  }

  String get modelHint {
    return switch (this) {
      ByokProviderType.none => 'Model default aplikasi',
      ByokProviderType.gemini => 'contoh: gemini-2.5-flash',
      ByokProviderType.openrouter => 'contoh: openai/gpt-4o-mini',
      ByokProviderType.openai => 'contoh: gpt-4o-mini',
      ByokProviderType.deepseek => 'contoh: deepseek-chat',
      ByokProviderType.groq => 'contoh: llama-3.3-70b-versatile',
    };
  }

  /// Nilai asing atau kosong selalu jatuh ke [none].
  static ByokProviderType fromWireName(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'gemini' => ByokProviderType.gemini,
      'openrouter' => ByokProviderType.openrouter,
      'openai' => ByokProviderType.openai,
      'deepseek' => ByokProviderType.deepseek,
      'groq' => ByokProviderType.groq,
      _ => ByokProviderType.none,
    };
  }
}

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

  String get displayName => provider.displayName;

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
