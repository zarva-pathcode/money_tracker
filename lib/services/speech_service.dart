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
      required void Function(String text) onResult,
      required String? localeId,
      required bool cancelOnError,
    });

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

  bool _isInitialized = false;
  bool _isListening = false;
  int _sessionId = 0;
  int? _activeSessionId;
  String _latestText = '';
  void Function(String? error)? _activeOnError;
  void Function(String status)? _activeOnStatus;

  static const List<String> _preferredLocales = [
    'id_ID',
    'id-ID',
    'in_ID',
    'in-ID',
  ];

  bool get isListening => _isListening;
  bool get isAvailable => _isInitialized;
  String get latestTranscript => _latestText;

  /// Inisialisasi dengan status bertipe agar UI bisa membedakan izin vs layanan.
  Future<SpeechInitResult> initializeWithStatus() async {
    if (_isInitialized) return SpeechInitResult.ready;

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
    _isListening = false;
    _activeSessionId = null;
    _clearCallbacks();
    callback?.call(error.errorMsg);
  }

  void _handlePluginStatus(String status) {
    if (status == 'done' || status == 'notListening') {
      _isListening = false;
    }
    _activeOnStatus?.call(status);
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
    required void Function(String text) onResult,
    required String? localeId,
    required bool cancelOnError,
  }) async {
    await _speech.listen(
      onResult: (result) {
        if (result.recognizedWords.isNotEmpty) {
          onResult(result.recognizedWords);
        }
      },
      listenOptions: stt.SpeechListenOptions(
        localeId: localeId,
        cancelOnError: cancelOnError,
        listenMode: stt.ListenMode.confirmation,
      ),
    );
  }

  Future<void> startListening({
    required void Function(String text) onResult,
    void Function(String? error)? onError,
    void Function(String status)? onStatus,
  }) async {
    if (_isListening) return;

    if (!_isInitialized) {
      onError?.call('error_not_initialized');
      return;
    }

    final session = ++_sessionId;
    _activeSessionId = session;
    _isListening = true;
    _latestText = '';
    _activeOnError = onError;
    _activeOnStatus = onStatus;

    try {
      final localeId = await _resolveLocaleId();
      if (_activeSessionId != session || !_isListening) return;

      await _listenStarter(
        onResult: (text) {
          if (_activeSessionId != session) return;
          _latestText = text;
          onResult(text);
        },
        localeId: localeId,
        cancelOnError: true,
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

  /// Menghentikan sesi dengar dan mengembalikan transkrip terakhir.
  Future<String> stopListening() async {
    final previous = _latestText;
    final session = _activeSessionId;
    _isListening = false;
    if (!_isInitialized || session == null) {
      _clearCallbacks();
      _activeSessionId = null;
      return previous;
    }

    try {
      await _stopInvoker();
    } catch (error, stackTrace) {
      AppLogger.warn('SPEECH', 'Gagal menghentikan rekaman', error);
      AppLogger.debug('SPEECH', stackTrace.toString());
    }

    if (_activeSessionId == session) {
      _activeSessionId = null;
      _clearCallbacks();
    }
    final latest = _latestText.trim();
    return latest.isEmpty ? previous : latest;
  }

  /// Membatalkan sesi tanpa menyimpan transkrip dan mengabaikan callback telat.
  Future<void> cancelListening() async {
    _sessionId++;
    final shouldCancel = _isInitialized;
    _isListening = false;
    _activeSessionId = null;
    _latestText = '';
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
    _isListening = false;
    _activeSessionId = null;
    _latestText = '';
    _clearCallbacks();
    _isInitialized = false;
    // Pastikan plugin tetap dibersihkan walau inisialisasi belum selesai.
    unawaited(_safeCancel());
  }
}
