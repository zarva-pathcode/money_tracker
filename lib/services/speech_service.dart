import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService {
  static final SpeechService _instance = SpeechService._();
  factory SpeechService() => _instance;

  SpeechService._();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;
  void Function(String? error)? _activeOnError;
  void Function(String status)? _activeOnStatus;

  bool get isListening => _isListening;
  bool get isAvailable => _isInitialized;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    _isInitialized = await _speech.initialize(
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
    return _isInitialized;
  }

  Future<bool> requestPermission() async {
    if (_isInitialized) return true;
    return initialize();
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
    } catch (_) {
      _isListening = false;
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
