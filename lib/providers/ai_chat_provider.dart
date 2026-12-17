import 'dart:async';

import 'package:flutter/foundation.dart';

import '../features/ai/models/chat_action.dart';
import '../models/agentic_execution_receipt.dart';
import '../models/ai_chat.dart';
import '../models/ai_chat_session.dart';
import '../models/financial_plan.dart';
import '../services/ai_chat_history_service.dart';
import '../services/ai_service.dart';
import '../utils/ai_prompt_guard.dart';
import '../utils/app_logger.dart';

/// Empat state UI Asisten Keuangan.
enum AiChatStatus { idle, loading, success, error }

/// Sumber `financialContext` yang dipanggil setiap kali mengirim pesan.
typedef AiFinancialContextBuilder = Map<String, dynamic> Function();

/// Menyimpan state percakapan dan riwayat sesi Asisten Keuangan.
///
/// Provider hanya menjembatani UI, [AiService], dan [AiChatHistoryService];
/// tidak ada I/O langsung atau perhitungan bisnis di sini. Request yang sudah
/// dibatalkan tidak boleh menimpa state terbaru.
class AiChatProvider extends ChangeNotifier {
  AiChatProvider({
    required AiService aiService,
    AiChatHistoryService? historyService,
    DateTime Function()? now,
    AiFinancialContextBuilder? financialContextBuilder,
    void Function(int remainingQuota)? onQuotaUpdated,
    void Function(int remainingQuota, int? quotaLimit)? onQuotaSnapshot,
  }) : _aiService = aiService,
       _historyService = historyService,
       _now = now ?? DateTime.now,
       _financialContextBuilder = financialContextBuilder,
       _onQuotaUpdated = onQuotaUpdated,
       _onQuotaSnapshot = onQuotaSnapshot {
    if (_historyService != null) {
      unawaited(loadSessions());
    }
  }

  final AiService _aiService;
  final AiChatHistoryService? _historyService;
  final DateTime Function() _now;
  final AiFinancialContextBuilder? _financialContextBuilder;
  final void Function(int remainingQuota)? _onQuotaUpdated;
  final void Function(int remainingQuota, int? quotaLimit)? _onQuotaSnapshot;

  AiChatStatus _status = AiChatStatus.idle;
  AiChatSuccess? _success;
  AiChatError? _error;
  String? _lastPrompt;
  String? _promptValidationMessage;
  List<AiChatMessage> _history = const <AiChatMessage>[];
  AiChatMode _mode = AiChatMode.fast;
  String? _activeSessionId;
  List<AiChatSession> _sessions = const <AiChatSession>[];
  bool _isHistoryLoaded = false;
  int _requestId = 0;
  int _sessionCounter = 0;
  Duration? _lastThinkingDuration;
  bool _isFreshReply = false;
  int _replySequence = 0;
  bool _disposed = false;
  Future<void> _saveChain = Future<void>.value();

  AiChatStatus get status => _status;
  AiChatMode get mode => _mode;
  AiChatSuccess? get success => _success;
  AiChatError? get error => _error;
  String? get lastPrompt => _lastPrompt;
  String? get promptValidationMessage => _promptValidationMessage;
  bool get isLoading => _status == AiChatStatus.loading;
  List<AiChatMessage> get history => List<AiChatMessage>.unmodifiable(_history);
  String? get activeSessionId => _activeSessionId;
  List<AiChatSession> get sessions =>
      List<AiChatSession>.unmodifiable(_sessions);
  bool get isHistoryLoaded => _isHistoryLoaded;
  Duration? get lastThinkingDuration => _lastThinkingDuration;
  bool get isFreshReply => _isFreshReply;
  int get replySequence => _replySequence;

  /// Memuat daftar sesi percakapan dari Hive secara offline-first.
  Future<void> loadSessions() async {
    final service = _historyService;
    if (service == null) return;
    try {
      final loaded = await service.loadSessions();
      if (_disposed) return;
      _sessions = loaded;
      _isHistoryLoaded = true;
      _notify();
    } catch (error, stackTrace) {
      if (_disposed) return;
      _isHistoryLoaded = true;
      AppLogger.warn('AI_HISTORY', 'Gagal memuat riwayat sesi', error);
      AppLogger.debug('AI_HISTORY', stackTrace.toString());
      _notify();
    }
  }

  /// Mengganti mode untuk request berikutnya.
  void setMode(AiChatMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    AppLogger.debug('AI', 'mode=${mode.name}');
    _notify();
  }

  /// Mengirim pertanyaan baru. Input tidak bermakna ditolak sebelum request.
  ///
  /// [answeredAskUserIndex] menandai kartu `ask_user` pada indeks tersebut
  /// sebagai sudah terjawab sebelum pesan balasan dikirim.
  Future<void> ask(String prompt, {int? answeredAskUserIndex}) async {
    final trimmed = prompt.trim();
    final validationError = AiPromptGuard.validate(prompt);
    if (validationError != null) {
      _promptValidationMessage = validationError;
      AppLogger.debug('AI', 'Prompt ditolak guard klien');
      _notify();
      return;
    }
    _promptValidationMessage = null;

    if (answeredAskUserIndex != null &&
        answeredAskUserIndex >= 0 &&
        answeredAskUserIndex < _history.length) {
      final next = List<AiChatMessage>.from(_history);
      next[answeredAskUserIndex] = next[answeredAskUserIndex].copyWith(
        answeredQuestions: true,
      );
      _history = List<AiChatMessage>.unmodifiable(next);
    }

    final requestId = ++_requestId;
    final gatewayHistory = _gatewayHistory();
    final now = _now();
    final sessionId = _ensureActiveSessionId(now);
    final existingSession = _findSession(sessionId);
    final pendingMessages = <AiChatMessage>[
      ..._history,
      AiChatMessage(role: 'user', text: trimmed),
    ];
    final pendingSession = AiChatSession(
      id: sessionId,
      title: existingSession?.title ?? AiChatSession.buildTitle(trimmed),
      createdAt: existingSession?.createdAt ?? now,
      updatedAt: now,
      messages: List<AiChatMessage>.unmodifiable(pendingMessages),
    );
    _upsertMemorySession(pendingSession);

    _lastPrompt = trimmed;
    _lastThinkingDuration = null;
    _isFreshReply = false;
    _status = AiChatStatus.loading;
    _success = null;
    _error = null;
    _notify();

    if (_historyService != null) {
      _enqueueHistoryOp(() => _safeSave(pendingSession));
    }

    try {
      final response = await _aiService.send(
        AiChatRequest(
          message: trimmed,
          history: gatewayHistory,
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
          _history = _appendExchange(trimmed, success);
          final replyTime = _now();
          _lastThinkingDuration =
              replyTime.isAfter(now) ? replyTime.difference(now) : Duration.zero;
          _isFreshReply = true;
          _replySequence++;
          final currentSession = _findSession(sessionId) ?? pendingSession;
          final completedSession = currentSession.copyWith(
            updatedAt: replyTime,
            messages: List<AiChatMessage>.unmodifiable(_history),
          );
          _upsertMemorySession(completedSession);

          if (success.remainingQuota != null) {
            _onQuotaUpdated?.call(success.remainingQuota!);
            _onQuotaSnapshot?.call(success.remainingQuota!, success.quotaLimit);
          }
          AppLogger.info(
            'AI',
            'state=success replyLength=${success.reply.length}',
          );
          _notify();
          if (_historyService != null) {
            await _enqueueHistoryOp(() => _safeSave(completedSession));
          }
          return;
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
    if (isLoading) return;
    final prompt = _lastPrompt;
    if (prompt == null || prompt.isEmpty) return;

    if (_status == AiChatStatus.success) {
      _dropLastExchange(prompt);
    }
    await ask(prompt);
  }

  /// Menghapus pesan guard klien saat pengguna mulai mengubah input.
  void clearPromptValidation() {
    if (_promptValidationMessage == null) return;
    _promptValidationMessage = null;
    _notify();
  }

  /// Menghentikan request aktif dan kembali ke state idle.
  void cancel() {
    _requestId++;
    _aiService.cancel();
    _status = AiChatStatus.idle;
    _success = null;
    _error = null;
    _promptValidationMessage = null;
    _lastThinkingDuration = null;
    _isFreshReply = false;
    AppLogger.debug('AI', 'state=idle (cancel)');
    _notify();
  }

  /// Memulai sesi kosong baru dan membatalkan request yang sedang berjalan.
  void startNewSession() {
    _requestId++;
    _aiService.cancel();
    _activeSessionId = null;
    _history = const <AiChatMessage>[];
    _lastPrompt = null;
    _promptValidationMessage = null;
    _status = AiChatStatus.idle;
    _success = null;
    _error = null;
    _lastThinkingDuration = null;
    _isFreshReply = false;
    AppLogger.debug('AI', 'state=idle (new session)');
    _notify();
  }

  /// Alias reset percakapan ke sesi kosong baru.
  void reset() => startNewSession();

  /// Membuka sesi lama dari riwayat dan membatalkan request yang sedang berjalan.
  void openSession(String id) {
    final session = _findSession(id);
    if (session == null) return;

    _requestId++;
    _aiService.cancel();
    _activeSessionId = session.id;
    _lastThinkingDuration = null;
    _isFreshReply = false;

    final msgs = session.messages;
    if (msgs.isEmpty) {
      _history = const <AiChatMessage>[];
      _lastPrompt = null;
      _success = null;
      _error = null;
      _status = AiChatStatus.idle;
      _notify();
      return;
    }

    final lastMsg = msgs.last;
    if (lastMsg.role == 'model') {
      _history = List<AiChatMessage>.unmodifiable(msgs);
      _lastPrompt =
          msgs
              .where((entry) => entry.role == 'user')
              .map((entry) => entry.text)
              .lastOrNull ??
          session.title;
      _success = AiChatSuccess(
        reply: lastMsg.text,
        insightCard: lastMsg.insightCard,
        suggestedActions: lastMsg.suggestedActions,
        meta: lastMsg.meta,
        action:
            lastMsg.action ??
            const ChatAnswerOnlyAction(),
      );
      _error = null;
      _status = AiChatStatus.success;
    } else {
      _history = List<AiChatMessage>.unmodifiable(
        msgs.sublist(0, msgs.length - 1),
      );
      _lastPrompt = lastMsg.text;
      _success = null;
      _error = const AiChatError(
        code: 'UNFINISHED_REPLY',
        message: 'Jawaban sebelumnya belum selesai diterima. Coba kirim ulang.',
        retryable: true,
      );
      _status = AiChatStatus.error;
    }
    _notify();
  }

  /// Menghapus sesi dari riwayat; bila sesi aktif ikut terhapus, reset bersih.
  Future<void> deleteSession(String id) async {
    final wasActive = _activeSessionId == id;
    _sessions = _sessions
        .where((session) => session.id != id)
        .toList(growable: false);

    if (wasActive) {
      startNewSession();
    } else {
      _notify();
    }

    if (_historyService != null) {
      await _enqueueHistoryOp(() => _safeDelete(id));
    }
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

  List<AiChatMessage> _gatewayHistory() {
    if (_history.length <= 10) return _history;
    return _history.sublist(_history.length - 10);
  }

  List<AiChatMessage> _appendExchange(String prompt, AiChatSuccess success) {
    final action = success.action;
    final isProposal =
        action is ChatProposePlanAction || action is ChatProposeRevisionAction;
    final next = <AiChatMessage>[];
    for (final message in _history) {
      if (isProposal &&
          message.isProposal &&
          message.actionStatus == ChatActionStatus.pending) {
        next.add(
          message.copyWith(actionStatus: ChatActionStatus.superseded),
        );
      } else {
        next.add(message);
      }
    }
    next.add(AiChatMessage(role: 'user', text: prompt));
    next.add(
      AiChatMessage(
        role: 'model',
        text: success.reply,
        insightCard: success.insightCard,
        suggestedActions: success.suggestedActions,
        meta: success.meta,
        action: action,
        actionStatus: isProposal ? ChatActionStatus.pending : null,
      ),
    );
    return List<AiChatMessage>.unmodifiable(next);
  }

  /// Memperbarui aksi kartu di riwayat (mis. opsi hasil edit manual).
  Future<void> updateProposalOption(
    int messageIndex,
    AiPlannerOptionDraft draft,
  ) async {
    if (messageIndex < 0 || messageIndex >= _history.length) return;
    final message = _history[messageIndex];
    final action = message.action;
    ChatAction? updated;
    if (action is ChatProposePlanAction) {
      updated = action.copyWith(planOption: draft);
    } else if (action is ChatProposeRevisionAction) {
      updated = action.copyWith(revisedOption: draft);
    }
    if (updated == null) return;
    await _replaceMessage(
      messageIndex,
      message.copyWith(action: updated),
    );
  }

  /// Mencatat hasil eksekusi/rollback proposal di riwayat dan Hive.
  Future<void> recordActionOutcome(
    int messageIndex,
    ChatActionStatus status, {
    AgenticExecutionReceipt? receipt,
  }) async {
    if (messageIndex < 0 || messageIndex >= _history.length) return;
    final message = _history[messageIndex];
    if (message.role != 'model') return;
    await _replaceMessage(
      messageIndex,
      message.copyWith(
        actionStatus: status,
        executionReceipt: receipt ?? message.executionReceipt,
      ),
    );
  }

  /// Mengirim jawaban kartu `ask_user` sekaligus menandai kartu terjawab.
  Future<void> submitAskUserAnswer(int messageIndex, String replyText) {
    return ask(replyText, answeredAskUserIndex: messageIndex);
  }

  Future<void> _replaceMessage(
    int index,
    AiChatMessage updated,
  ) async {
    final next = List<AiChatMessage>.from(_history);
    next[index] = updated;
    _history = List<AiChatMessage>.unmodifiable(next);
    _notify();
    if (_historyService == null) return;
    final sessionId = _activeSessionId;
    if (sessionId == null) return;
    final existing = _findSession(sessionId);
    if (existing == null) return;
    final updatedSession = existing.copyWith(
      updatedAt: _now(),
      messages: _history,
    );
    _upsertMemorySession(updatedSession);
    await _enqueueHistoryOp(() => _safeSave(updatedSession));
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
    _history = List<AiChatMessage>.unmodifiable(next);
  }

  String _ensureActiveSessionId(DateTime now) {
    if (_activeSessionId != null) return _activeSessionId!;
    _sessionCounter++;
    final generated = 'ai_${now.microsecondsSinceEpoch}_$_sessionCounter';
    _activeSessionId = generated;
    return generated;
  }

  AiChatSession? _findSession(String id) {
    for (final session in _sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  void _upsertMemorySession(AiChatSession updated) {
    final next = <AiChatSession>[
      updated,
      ..._sessions.where((session) => session.id != updated.id),
    ];
    next.sort((a, b) {
      final byUpdated = b.updatedAt.compareTo(a.updatedAt);
      if (byUpdated != 0) return byUpdated;
      return b.createdAt.compareTo(a.createdAt);
    });
    _sessions =
        next.length <= AiChatHistoryService.maxSessions
            ? List<AiChatSession>.unmodifiable(next)
            : List<AiChatSession>.unmodifiable(
              next.sublist(0, AiChatHistoryService.maxSessions),
            );
  }

  Future<void> _enqueueHistoryOp(Future<void> Function() op) {
    _saveChain = _saveChain.then((_) => op());
    return _saveChain;
  }

  Future<void> _safeSave(AiChatSession session) async {
    try {
      await _historyService?.saveSession(session);
    } catch (error, stackTrace) {
      AppLogger.warn('AI_HISTORY', 'Gagal menyimpan sesi AI', error);
      AppLogger.debug('AI_HISTORY', stackTrace.toString());
    }
  }

  Future<void> _safeDelete(String id) async {
    try {
      await _historyService?.deleteSession(id);
    } catch (error, stackTrace) {
      AppLogger.warn('AI_HISTORY', 'Gagal menghapus sesi AI', error);
      AppLogger.debug('AI_HISTORY', stackTrace.toString());
    }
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
