import 'dart:async';

import 'package:speech_to_text/speech_recognition_error.dart' as stt_error;
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../utils/app_logger.dart';

enum SpeechInitStatus { ready, permissionDenied, serviceUnavailable, error }

class SpeechInitResult {
  final SpeechInitStatus status;
  final String message;

  const SpeechInitResult(this.status, this.message);

  bool get isReady => status == SpeechInitStatus.ready;

  static const ready = SpeechInitResult(
    SpeechInitStatus.ready,
    'Layanan pengenalan suara siap.',
  );
  static const permissionDenied = SpeechInitResult(
    SpeechInitStatus.permissionDenied,
    'Izin mikrofon belum diberikan. Aktifkan izin mikrofon di Pengaturan '
    'untuk memakai pencatatan suara.',
  );
  static const serviceUnavailable = SpeechInitResult(
    SpeechInitStatus.serviceUnavailable,
    'Layanan pengenalan suara Google/perangkat tidak tersedia atau belum '
    'aktif. Pastikan layanan suara sudah diaktifkan.',
  );
  static const error = SpeechInitResult(
    SpeechInitStatus.error,
    'Gagal menyiapkan mikrofon. Coba lagi.',
  );
}

typedef SpeechPermissionCheck = Future<bool> Function();

typedef SpeechInitializer =
    Future<bool> Function({
      stt.SpeechErrorListener? onError,
      stt.SpeechStatusListener? onStatus,
    });

typedef SpeechLocalesLoader = Future<List<String>> Function();

typedef SpeechListenStarter =
    Future<void> Function({
      required void Function(String text, bool isFinal) onResult,
      required String? localeId,
      required bool cancelOnError,
      required bool holdToTalk,
      void Function(double level)? onSoundLevel,
    });

typedef SpeechSoundLevelListener = void Function(double level);

typedef SpeechStopper = Future<void> Function();
typedef SpeechCanceller = Future<void> Function();

class SpeechService {
  static final SpeechService _instance = SpeechService._();
  factory SpeechService() => _instance;

  SpeechService._({
    stt.SpeechToText? speech,
    SpeechInitializer? initializer,
    SpeechPermissionCheck? permissionCheck,
    SpeechLocalesLoader? localesLoader,
    SpeechListenStarter? listenStarter,
    SpeechStopper? stopInvoker,
    SpeechCanceller? cancelInvoker,
  }) {
    _speech = speech ?? stt.SpeechToText();
    _initialize =
        initializer ??
        ({
          stt.SpeechErrorListener? onError,
          stt.SpeechStatusListener? onStatus,
        }) => _speech.initialize(onError: onError, onStatus: onStatus);
    _permissionCheck = permissionCheck ?? (() => _speech.hasPermission);
    _localesLoader = localesLoader ?? _loadAvailableLocales;
    _listenStarter = listenStarter ?? _startNativeListen;
    _stopInvoker = stopInvoker ?? _speech.stop;
    _cancelInvoker = cancelInvoker ?? _speech.cancel;
  }

  factory SpeechService.forTesting({
    required SpeechInitializer initializer,
    required SpeechPermissionCheck permissionCheck,
    SpeechLocalesLoader? localesLoader,
    SpeechListenStarter? listenStarter,
    SpeechStopper? stopInvoker,
    SpeechCanceller? cancelInvoker,
  }) {
    return SpeechService._(
      initializer: initializer,
      permissionCheck: permissionCheck,
      localesLoader: localesLoader,
      listenStarter: listenStarter,
      stopInvoker: stopInvoker,
      cancelInvoker: cancelInvoker,
    );
  }

  late final stt.SpeechToText _speech;
  late final SpeechInitializer _initialize;
  late final SpeechPermissionCheck _permissionCheck;
  late final SpeechLocalesLoader _localesLoader;
  late final SpeechListenStarter _listenStarter;
  late final SpeechStopper _stopInvoker;
  late final SpeechCanceller _cancelInvoker;

  static const Duration finishGraceWindow = Duration(milliseconds: 500);
  static const Duration _soundLevelThrottle = Duration(milliseconds: 50);

  bool _isInitialized = false;
  bool _isListening = false;
  int _sessionId = 0;
  int? _activeSessionId;
  String _latestText = '';
  String _latestPartialTranscript = '';
  bool _latestResultIsFinal = false;
  Completer<String>? _finalWaiter;
  Timer? _finishGraceTimer;
  Future<SpeechInitResult>? _initFuture;
  void Function(String? error)? _activeOnError;
  void Function(String status)? _activeOnStatus;
  void Function(double level)? _activeOnSoundLevel;
  DateTime? _lastSoundLevelAt;

  static const List<String> _preferredLocales = [
    'id_ID',
    'id-ID',
    'in_ID',
    'in-ID',
  ];

  bool get isListening => _isListening;
  bool get isAvailable => _isInitialized;
  String get latestTranscript => _latestText;
  String get latestPartialTranscript => _latestPartialTranscript;

  /// Pre-warm aman: hanya inisialisasi bila izin mikrofon sudah granted.
  ///
  /// Tidak memanggil permintaan izin popup; jika izin belum ada, pemanggilan
  /// dilewati dan akan ditangani saat pengguna menekan tombol rekam.
  Future<bool> prewarmIfPermitted() async {
    if (_isInitialized) return true;

    bool granted;
    try {
      granted = await _permissionCheck();
    } catch (error, stackTrace) {
      AppLogger.warn('SPEECH', 'Pre-warm cek izin mikrofon gagal', error);
      AppLogger.debug('SPEECH', stackTrace.toString());
      return false;
    }
    if (!granted) return false;

    final result = await initializeWithStatus();
    return result.isReady;
  }

  /// Inisialisasi dengan status bertipe agar UI bisa membedakan izin vs layanan.
  Future<SpeechInitResult> initializeWithStatus() {
    if (_isInitialized) return Future.value(SpeechInitResult.ready);
    final pending = _initFuture;
    if (pending != null) return pending;

    final future = _initializeWithStatusInternal().whenComplete(() {
      _initFuture = null;
    });
    _initFuture = future;
    return future;
  }

  Future<SpeechInitResult> _initializeWithStatusInternal() async {
    bool permissionGranted;
    try {
      permissionGranted = await _permissionCheck();
    } catch (error, stackTrace) {
      AppLogger.error('SPEECH', 'Cek izin mikrofon gagal', error, stackTrace);
      return SpeechInitResult.error;
    }

    try {
      _isInitialized = await _initialize(
        onError: _handlePluginError,
        onStatus: _handlePluginStatus,
      );
    } catch (error, stackTrace) {
      _isInitialized = false;
      AppLogger.error('SPEECH', 'Inisialisasi STT gagal', error, stackTrace);
      return permissionGranted
          ? SpeechInitResult.error
          : SpeechInitResult.permissionDenied;
    }

    if (_isInitialized) return SpeechInitResult.ready;
    if (!permissionGranted) return SpeechInitResult.permissionDenied;
    return SpeechInitResult.serviceUnavailable;
  }

  Future<bool> initialize() async {
    return (await initializeWithStatus()).isReady;
  }

  Future<bool> requestPermission() async {
    return (await initializeWithStatus()).isReady;
  }

  void _handlePluginError(stt_error.SpeechRecognitionError error) {
    final callback = _activeOnError;
    if (_activeSessionId == null) {
      _isListening = false;
      return;
    }
    _completePendingFinish();
    _isListening = false;
    _activeSessionId = null;
    _clearCallbacks();
    callback?.call(error.errorMsg);
  }

  void _handlePluginStatus(String status) {
    if (status == 'done' || status == 'notListening') {
      _isListening = false;
    }
    if (status == 'done') {
      _latestResultIsFinal = true;
      _completePendingFinish();
    }
    _activeOnStatus?.call(status);
  }

  void _handleSoundLevel(double rawLevel) {
    final callback = _activeOnSoundLevel;
    if (callback == null || !_isListening || _activeSessionId == null) return;

    final normalized =
        rawLevel.isFinite ? (rawLevel / 10).clamp(0.0, 1.0).toDouble() : 0.0;
    final now = DateTime.now();
    final last = _lastSoundLevelAt;
    if (last != null && now.difference(last) < _soundLevelThrottle) return;
    _lastSoundLevelAt = now;
    callback(normalized);
  }

  void _completePendingFinish() {
    _finishGraceTimer?.cancel();
    _finishGraceTimer = null;
    final waiter = _finalWaiter;
    _finalWaiter = null;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete(_latestText);
    }
  }

  void _cancelPendingFinish({String completeWith = ''}) {
    _finishGraceTimer?.cancel();
    _finishGraceTimer = null;
    final waiter = _finalWaiter;
    _finalWaiter = null;
    if (waiter != null && !waiter.isCompleted) {
      waiter.complete(completeWith);
    }
  }

  Future<String?> _resolveLocaleId() async {
    try {
      final available = await _localesLoader();
      for (final preferred in _preferredLocales) {
        final normalized = preferred.toLowerCase().replaceAll('_', '-');
        for (final locale in available) {
          if (locale.toLowerCase().replaceAll('_', '-') == normalized) {
            return locale;
          }
        }
      }
      return null;
    } catch (error, stackTrace) {
      AppLogger.warn(
        'SPEECH',
        'Daftar bahasa STT perangkat tidak tersedia, memakai bahasa sistem',
        error,
      );
      AppLogger.debug('SPEECH', stackTrace.toString());
      return null;
    }
  }

  Future<List<String>> _loadAvailableLocales() async {
    final locales = await _speech.locales();
    return locales.map((locale) => locale.localeId).toList(growable: false);
  }

  Future<void> _startNativeListen({
    required void Function(String text, bool isFinal) onResult,
    required String? localeId,
    required bool cancelOnError,
    required bool holdToTalk,
    void Function(double level)? onSoundLevel,
  }) async {
    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      onSoundLevelChange:
          onSoundLevel == null ? null : (level) => onSoundLevel(level),
      listenOptions: stt.SpeechListenOptions(
        localeId: localeId,
        cancelOnError: cancelOnError,
        listenMode: stt.ListenMode.confirmation,
        partialResults: true,
        pauseFor: holdToTalk ? null : const Duration(seconds: 2),
      ),
    );
  }

  Future<void> startListening({
    required void Function(String text) onResult,
    void Function(String? error)? onError,
    void Function(String status)? onStatus,
    void Function(double level)? onSoundLevel,
    bool holdToTalk = false,
  }) async {
    if (_isListening) return;

    if (!_isInitialized) {
      onError?.call('error_not_initialized');
      return;
    }

    _cancelPendingFinish();
    final session = ++_sessionId;
    _activeSessionId = session;
    _isListening = true;
    _latestText = '';
    _latestPartialTranscript = '';
    _latestResultIsFinal = false;
    _lastSoundLevelAt = null;
    _activeOnError = onError;
    _activeOnStatus = onStatus;
    _activeOnSoundLevel = onSoundLevel;

    try {
      final localeId = await _resolveLocaleId();
      if (_activeSessionId != session || !_isListening) return;

      await _listenStarter(
        onResult: (text, isFinal) {
          if (_activeSessionId != session) return;
          if (_latestResultIsFinal && !isFinal) return;

          final trimmed = text.trim();
          if (trimmed.isNotEmpty) {
            _latestText = text;
            _latestPartialTranscript = text;
            onResult(text);
          }
          if (isFinal) {
            _latestResultIsFinal = true;
            _completePendingFinish();
          }
        },
        localeId: localeId,
        cancelOnError: true,
        holdToTalk: holdToTalk,
        onSoundLevel:
            onSoundLevel == null ? null : (level) => _handleSoundLevel(level),
      );
    } catch (error, stackTrace) {
      if (_activeSessionId != session) return;
      _isListening = false;
      _activeSessionId = null;
      final callback = _activeOnError;
      _clearCallbacks();
      AppLogger.error('SPEECH', 'Gagal memulai rekaman', error, stackTrace);
      callback?.call('error_start_failed');
    }
  }

  /// Menghentikan sesi dengar dengan grace window untuk finalResult.
  Future<String> stopListening() async {
    final previous = _latestText;
    final session = _activeSessionId;
    _isListening = false;
    if (!_isInitialized || session == null) {
      _cancelPendingFinish();
      _clearCallbacks();
      _activeSessionId = null;
      return previous.trim();
    }

    if (_latestResultIsFinal) {
      unawaited(_invokeStopSafely());
      if (_activeSessionId == session) {
        _activeSessionId = null;
        _clearCallbacks();
      }
      final latest = _latestText.trim();
      return latest.isEmpty ? previous.trim() : latest;
    }

    final waiter = Completer<String>();
    _finalWaiter = waiter;
    var timedOut = false;
    _finishGraceTimer?.cancel();
    final timer = Timer(finishGraceWindow, () {
      timedOut = true;
      final partial = _latestText.trim();
      if (_activeSessionId == session) {
        _activeSessionId = null;
        _clearCallbacks();
      }
      if (!waiter.isCompleted) waiter.complete(partial);
    });
    _finishGraceTimer = timer;

    unawaited(_invokeStopSafely());

    String result;
    try {
      result = await waiter.future;
    } finally {
      timer.cancel();
      if (identical(_finishGraceTimer, timer)) _finishGraceTimer = null;
      if (identical(_finalWaiter, waiter)) _finalWaiter = null;
    }

    if (_activeSessionId == session) {
      _activeSessionId = null;
      _clearCallbacks();
    }
    if (timedOut) {
      unawaited(_safeCancel());
    }

    final latest = result.trim();
    return latest.isEmpty ? previous.trim() : latest;
  }

  Future<void> _invokeStopSafely() async {
    try {
      await _stopInvoker();
    } catch (error, stackTrace) {
      AppLogger.warn('SPEECH', 'Gagal menghentikan rekaman', error);
      AppLogger.debug('SPEECH', stackTrace.toString());
    }
  }

  /// Membatalkan sesi tanpa menyimpan transkrip dan mengabaikan callback telat.
  Future<void> cancelListening() async {
    _sessionId++;
    _cancelPendingFinish();
    final shouldCancel = _isInitialized;
    _isListening = false;
    _activeSessionId = null;
    _latestText = '';
    _latestPartialTranscript = '';
    _latestResultIsFinal = false;
    _lastSoundLevelAt = null;
    _clearCallbacks();
    if (!shouldCancel) return;
    try {
      await _cancelInvoker();
    } catch (error, stackTrace) {
      AppLogger.warn('SPEECH', 'Gagal membatalkan rekaman', error);
      AppLogger.debug('SPEECH', stackTrace.toString());
    }
  }

  Future<void> _safeCancel() async {
    try {
      await _cancelInvoker();
    } catch (error, stackTrace) {
      AppLogger.warn('SPEECH', 'Gagal membersihkan sesi rekaman', error);
      AppLogger.debug('SPEECH', stackTrace.toString());
    }
  }

  void _clearCallbacks() {
    _activeOnError = null;
    _activeOnStatus = null;
    _activeOnSoundLevel = null;
  }

  /// Memetakan kode error STT plugin ke pesan Bahasa Indonesia yang ramah.
  static String friendlyErrorMessage(String? error) {
    final code = (error ?? '').toLowerCase();
    if (code.contains('permission')) {
      return 'Izin mikrofon belum diberikan. Aktifkan izin mikrofon di '
          'Pengaturan untuk memakai pencatatan suara.';
    }
    if (code.contains('language')) {
      return 'Bahasa Indonesia belum tersedia di layanan pengenalan suara '
          'perangkat. Perbarui layanan suara atau coba lagi.';
    }
    if (code.contains('no_match') ||
        code.contains('speech_timeout') ||
        code.contains('done_no_result')) {
      return 'Suara tidak terdeteksi. Coba bicara lebih jelas dan dekatkan '
          'mikrofon.';
    }
    if (code.contains('network') ||
        code.contains('server') ||
        code.contains('too_many') ||
        code.contains('disconnected')) {
      return 'Layanan pengenalan suara sedang tidak dapat dijangkau. Periksa '
          'koneksi lalu coba lagi.';
    }
    if (code.contains('busy')) {
      return 'Layanan pengenalan suara sedang sibuk. Coba lagi sebentar.';
    }
    if (code.contains('audio')) {
      return 'Mikrofon sedang tidak dapat diakses. Periksa perangkat lalu coba '
          'lagi.';
    }
    if (code.contains('start_failed') || code.contains('not_initialized')) {
      return 'Gagal memulai rekaman suara. Coba lagi.';
    }
    return 'Gagal mengenali suara. Coba lagi.';
  }

  void dispose() {
    _sessionId++;
    _cancelPendingFinish();
    _isListening = false;
    _activeSessionId = null;
    _latestText = '';
    _latestPartialTranscript = '';
    _latestResultIsFinal = false;
    _lastSoundLevelAt = null;
    _clearCallbacks();
    _isInitialized = false;
    // Pastikan plugin tetap dibersihkan walau inisialisasi belum selesai.
    unawaited(_safeCancel());
  }
}
