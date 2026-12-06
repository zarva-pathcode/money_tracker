import '../models/byok_config.dart';

/// Hasil deteksi provider BYOK secara lokal di perangkat.
class ByokDetectionResult {
  const ByokDetectionResult({required this.provider, required this.isAmbiguous});

  final ByokProviderType? provider;
  final bool isAmbiguous;
}

/// Helper murni pencocokan pola prefix API key di perangkat.
///
/// Dilarang mengirim API key ke jaringan untuk menebak/probing provider.
class ByokKeyDetector {
  static final RegExp _deepseekPattern = RegExp(r'^sk-[0-9a-fA-F]{32}$');

  static ByokDetectionResult detect(String rawKey) {
    final key = rawKey.trim();
    if (key.isEmpty) {
      return const ByokDetectionResult(provider: null, isAmbiguous: true);
    }

    if (key.startsWith('AIza')) {
      return const ByokDetectionResult(
        provider: ByokProviderType.gemini,
        isAmbiguous: false,
      );
    }
    if (key.startsWith('sk-or-v1-') || key.startsWith('sk-or-')) {
      return const ByokDetectionResult(
        provider: ByokProviderType.openrouter,
        isAmbiguous: false,
      );
    }
    if (key.startsWith('gsk_')) {
      return const ByokDetectionResult(
        provider: ByokProviderType.groq,
        isAmbiguous: false,
      );
    }
    if (key.startsWith('sk-proj-') || key.startsWith('sk-svcacct-')) {
      return const ByokDetectionResult(
        provider: ByokProviderType.openai,
        isAmbiguous: false,
      );
    }
    if (_deepseekPattern.hasMatch(key)) {
      return const ByokDetectionResult(
        provider: ByokProviderType.deepseek,
        isAmbiguous: true,
      );
    }
    if (key.startsWith('sk-')) {
      return const ByokDetectionResult(
        provider: ByokProviderType.openai,
        isAmbiguous: true,
      );
    }

    return const ByokDetectionResult(provider: null, isAmbiguous: true);
  }
}
