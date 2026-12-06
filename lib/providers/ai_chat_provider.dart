import 'package:flutter/foundation.dart';

import '../models/ai_chat.dart';
import '../services/ai_service.dart';
import '../utils/app_logger.dart';

/// Empat state UI Asisten Keuangan.
enum AiChatStatus { idle, loading, success, error }

/// Sumber `financialContext` yang dipanggil setiap kali mengirim pesan.
typedef AiFinancialContextBuilder = Map<String, dynamic> Function();

/// Menyimpan state percakapan Asisten Keuangan.
///
/// Provider hanya menjembatani UI dan [AiService]; tidak ada I/O atau
/// perhitungan bisnis di sini. Request yang sudah dibatalkan tidak boleh
/// menimpa state terbaru, sehingga setiap request memakai token urut.
class AiChatProvider extends ChangeNotifier {
  AiChatProvider({
    required AiService aiService,
    AiFinancialContextBuilder? financialContextBuilder,
    void Function(int remainingQuota)? onQuotaUpdated,
    void Function(int remainingQuota, int? quotaLimit)? onQuotaSnapshot,
  }) : _aiService = aiService,
       _financialContextBuilder = financialContextBuilder,
       _onQuotaUpdated = onQuotaUpdated,
       _onQuotaSnapshot = onQuotaSnapshot;

  final AiService _aiService;
  final AiFinancialContextBuilder? _financialContextBuilder;
  final void Function(int remainingQuota)? _onQuotaUpdated;
  final void Function(int remainingQuota, int? quotaLimit)? _onQuotaSnapshot;

  AiChatStatus _status = AiChatStatus.idle;
  AiChatSuccess? _success;
  AiChatError? _error;
  String? _lastPrompt;
  List<AiChatMessage> _history = const <AiChatMessage>[];
  AiChatMode _mode = AiChatMode.fast;
  int _requestId = 0;
  bool _disposed = false;

  AiChatStatus get status => _status;
  AiChatMode get mode => _mode;
  AiChatSuccess? get success => _success;
  AiChatError? get error => _error;
  String? get lastPrompt => _lastPrompt;
  bool get isLoading => _status == AiChatStatus.loading;
  List<AiChatMessage> get history => List<AiChatMessage>.unmodifiable(_history);

  /// Mengganti mode untuk request berikutnya.
  void setMode(AiChatMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    AppLogger.debug('AI', 'mode=${mode.name}');
    _notify();
  }

  /// Mengirim pertanyaan baru. Prompt kosong diabaikan.
  Future<void> ask(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return;

    final requestId = ++_requestId;
    _lastPrompt = trimmed;
    _status = AiChatStatus.loading;
    _success = null;
    _error = null;
    _notify();

    try {
      final response = await _aiService.send(
        AiChatRequest(
          message: trimmed,
          history: _history,
          financialContext: _buildFinancialContext(),
          mode: _mode,
        ),
      );

      // Request lama, hasil yang dibatalkan, atau provider sudah dibuang:
      // jangan pernah menulis state lagi.
      if (_disposed || requestId != _requestId) return;

      switch (response) {
        case AiChatSuccess success:
          _success = success;
          _error = null;
          _status = AiChatStatus.success;
          _history = _appendExchange(trimmed, success.reply);
          if (success.remainingQuota != null) {
            _onQuotaUpdated?.call(success.remainingQuota!);
            _onQuotaSnapshot?.call(success.remainingQuota!, success.quotaLimit);
          }
          AppLogger.info(
            'AI',
            'state=success replyLength=${success.reply.length}',
          );
        case AiChatError error:
          _success = null;
          _error = error;
          _status = AiChatStatus.error;
          if (error.code == 'RATE_LIMITED') {
            _onQuotaUpdated?.call(0);
            _onQuotaSnapshot?.call(0, null);
          }
          AppLogger.warn(
            'AI',
            'state=error code=${error.code} retryable=${error.retryable}',
          );
        case AiChatCancelled():
          return;
      }
      _notify();
    } catch (error, stackTrace) {
      if (_disposed || requestId != _requestId) return;
      _success = null;
      _error = const AiChatError(
        code: 'CLIENT_ERROR',
        message: 'Asisten tidak bisa dihubungi. Coba lagi sebentar.',
        retryable: true,
      );
      _status = AiChatStatus.error;
      AppLogger.error(
        'AI',
        'Provider gagal memproses request',
        error,
        stackTrace,
      );
      _notify();
    }
  }

  /// Mengulang prompt terakhir. Jika jawaban sebelumnya sukses, percakapan
  /// terakhir diganti agar riwayat tidak menduplikasi pertanyaan yang sama.
  Future<void> retry() async {
    final prompt = _lastPrompt;
    if (prompt == null || prompt.isEmpty) return;

    if (_status == AiChatStatus.success) {
      _dropLastExchange(prompt);
    }
    await ask(prompt);
  }

  /// Menghentikan request aktif dan kembali ke state idle.
  void cancel() {
    _requestId++;
    _aiService.cancel();
    _status = AiChatStatus.idle;
    _success = null;
    _error = null;
    AppLogger.debug('AI', 'state=idle (cancel)');
    _notify();
  }

  /// Memulai percakapan baru dan membuang riwayat.
  void reset() {
    _requestId++;
    _aiService.cancel();
    _history = const <AiChatMessage>[];
    _lastPrompt = null;
    _status = AiChatStatus.idle;
    _success = null;
    _error = null;
    AppLogger.debug('AI', 'state=idle (reset)');
    _notify();
  }

  Map<String, dynamic> _buildFinancialContext() {
    final builder = _financialContextBuilder;
    if (builder == null) return const <String, dynamic>{};
    try {
      return builder();
    } catch (error) {
      AppLogger.warn('AI', 'financialContext gagal', error);
      return const <String, dynamic>{};
    }
  }

  List<AiChatMessage> _appendExchange(String prompt, String reply) {
    final next = <AiChatMessage>[
      ..._history,
      AiChatMessage(role: 'user', text: prompt),
      AiChatMessage(role: 'model', text: reply),
    ];
    return next.length <= 10 ? next : next.sublist(next.length - 10);
  }

  void _dropLastExchange(String prompt) {
    if (_history.isEmpty) return;
    final next = <AiChatMessage>[..._history];
    if (next.isNotEmpty && next.last.role == 'model') next.removeLast();
    if (next.isNotEmpty &&
        next.last.role == 'user' &&
        next.last.text == prompt) {
      next.removeLast();
    }
    _history = next;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    _aiService.cancel();
    super.dispose();
  }
}
