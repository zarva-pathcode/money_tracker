/// Konfigurasi tunggal AI Gateway.
///
/// Nilai diisi lewat `--dart-define` agar token tidak tersimpan di source:
/// `AI_GATEWAY_BASE_URL` dan `AI_GATEWAY_APP_TOKEN`. Tanpa keduanya,
/// [GatewayAiService] mengembalikan error konfigurasi yang ramah, bukan crash.
class AiGatewayConfig {
  static const String baseUrl = String.fromEnvironment('AI_GATEWAY_BASE_URL');
  static const String appToken = String.fromEnvironment('AI_GATEWAY_APP_TOKEN');

  /// Batas waktu satu request; worker punya timeout upstream 25 detik.
  static const Duration timeout = Duration(seconds: 30);

  /// Acuan visual sementara jika gateway hanya mengirim `remainingQuota`
  /// tanpa batas total harian (`quotaLimit`).
  static const int defaultDailyChatQuota = 20;

  static bool get isConfigured =>
      baseUrl.trim().isNotEmpty && appToken.trim().isNotEmpty;
}
