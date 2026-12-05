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

class SpeechService {
  static final SpeechService _instance = SpeechService._();
  factory SpeechService() => _instance;

  SpeechService._({
    stt.SpeechToText? speech,
    SpeechInitializer? initializer,
    SpeechPermissionCheck? permissionCheck,
  }) {
    _speech = speech ?? stt.SpeechToText();
    _initialize =
        initializer ??
        ({
          stt.SpeechErrorListener? onError,
          stt.SpeechStatusListener? onStatus,
        }) => _speech.initialize(onError: onError, onStatus: onStatus);
    _permissionCheck = permissionCheck ?? (() => _speech.hasPermission);
  }

  factory SpeechService.forTesting({
    required SpeechInitializer initializer,
    required SpeechPermissionCheck permissionCheck,
  }) {
    return SpeechService._(
      initializer: initializer,
      permissionCheck: permissionCheck,
    );
  }

  late final stt.SpeechToText _speech;
  late final SpeechInitializer _initialize;
  late final SpeechPermissionCheck _permissionCheck;
  bool _isInitialized = false;
  bool _isListening = false;
  void Function(String? error)? _activeOnError;
  void Function(String status)? _activeOnStatus;

  bool get isListening => _isListening;
  bool get isAvailable => _isInitialized;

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
        onError: (err) {
          _isListening = false;
          _activeOnError?.call(err.errorMsg);
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
          }
          _activeOnStatus?.call(status);
        },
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

  Future<void> startListening({
    required void Function(String text) onResult,
    void Function(String? error)? onError,
    void Function(String status)? onStatus,
  }) async {
    if (_isListening) return;

    if (!_isInitialized) {
      onError?.call('Speech-to-text belum diinisialisasi');
      return;
    }

    _activeOnError = onError;
    _activeOnStatus = onStatus;
    _isListening = true;
    try {
      await _speech.listen(
        onResult: (result) {
          if (result.recognizedWords.isNotEmpty) {
            onResult(result.recognizedWords);
          }
        },
        listenOptions: stt.SpeechListenOptions(
          localeId: 'id_ID',
          cancelOnError: true,
          listenMode: stt.ListenMode.confirmation,
        ),
      );
    } catch (error, stackTrace) {
      _isListening = false;
      AppLogger.error('SPEECH', 'Gagal memulai rekaman', error, stackTrace);
      onError?.call('Gagal memulai rekaman suara');
    }
  }

  Future<void> stopListening() async {
    if (!_isListening) return;
    _isListening = false;
    await _speech.stop();
  }

  void dispose() {
    _isListening = false;
    _activeOnError = null;
    _activeOnStatus = null;
    _speech.stop();
  }
}
