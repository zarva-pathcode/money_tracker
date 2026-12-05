import '../models/ai_chat.dart';

/// Kontrak layanan Asisten Keuangan.
///
/// Implementasi produksi nanti memanggil AI Gateway. Untuk fase ini hanya
/// [MockAiService] yang dipakai agar seluruh alur UI bisa diuji lokal.
abstract interface class AiService {
  /// Mengirim request dan menunggu satu response utuh.
  ///
  /// [cancel] membatalkan request yang sedang berjalan; hasilnya dikirim
  /// sebagai [AiChatCancelled].
  Future<AiChatResponse> send(AiChatRequest request);

  /// Membatalkan request aktif, jika ada.
  void cancel();
}
