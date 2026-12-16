import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/speech_service.dart';
import 'package:speech_to_text/speech_recognition_error.dart' as stt;

void main() {
  group('SpeechService.initializeWithStatus', () {
    test(
      'izin granted tetapi initialize false -> serviceUnavailable',
      () async {
        final service = SpeechService.forTesting(
          permissionCheck: () async => true,
          initializer: ({onError, onStatus}) async => false,
        );

        final result = await service.initializeWithStatus();

        expect(result.status, SpeechInitStatus.serviceUnavailable);
        expect(result.message.toLowerCase(), contains('layanan'));
        expect(
          result.message.toLowerCase(),
          isNot(contains('izin mikrofon belum')),
        );
      },
    );

    test('izin mikrofon denied -> permissionDenied', () async {
      final service = SpeechService.forTesting(
        permissionCheck: () async => false,
        initializer: ({onError, onStatus}) async => false,
      );

      final result = await service.initializeWithStatus();

      expect(result.status, SpeechInitStatus.permissionDenied);
      expect(result.message.toLowerCase(), contains('izin mikrofon'));
    });

    test('izin granted dan initialize true -> ready', () async {
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
      );

      final result = await service.initializeWithStatus();

      expect(result.status, SpeechInitStatus.ready);
      expect(result.isReady, isTrue);
    });

    test('initialize melempar error -> status error tanpa crash', () async {
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => throw StateError('boom'),
      );

      final result = await service.initializeWithStatus();

      expect(result.status, SpeechInitStatus.error);
      expect(result.message, isNotEmpty);
    });
  });

  group('SpeechService listening, locale, stop, dan error', () {
    test('memakai id_ID saat tersedia di perangkat', () async {
      String? usedLocale;
      var listenCalls = 0;
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
        localesLoader: () async => ['en_US', 'id_ID'],
        listenStarter: ({
          required onResult,
          required localeId,
          required cancelOnError,
        }) async {
          listenCalls++;
          usedLocale = localeId;
          expect(cancelOnError, isTrue);
        },
        stopInvoker: () async {},
        cancelInvoker: () async {},
      );

      expect((await service.initializeWithStatus()).isReady, isTrue);
      await service.startListening(onResult: (_) {});

      expect(listenCalls, 1);
      expect(usedLocale, 'id_ID');
      await service.cancelListening();
    });

    test('fallback ke bahasa sistem bila id_ID tidak tersedia', () async {
      String? usedLocale = 'belum-diubah';
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
        localesLoader: () async => ['en_US'],
        listenStarter: ({
          required onResult,
          required localeId,
          required cancelOnError,
        }) async {
          usedLocale = localeId;
        },
        stopInvoker: () async {},
        cancelInvoker: () async {},
      );

      await service.initializeWithStatus();
      await service.startListening(onResult: (_) {});

      expect(usedLocale, isNull);
      await service.cancelListening();
    });

    test('localesLoader gagal tetap mulai tanpa locale paksa', () async {
      String? usedLocale = 'belum-diubah';
      var listenCalls = 0;
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
        localesLoader: () async => throw StateError('platform error'),
        listenStarter: ({
          required onResult,
          required localeId,
          required cancelOnError,
        }) async {
          listenCalls++;
          usedLocale = localeId;
        },
        stopInvoker: () async {},
        cancelInvoker: () async {},
      );

      await service.initializeWithStatus();
      await service.startListening(onResult: (_) {});

      expect(listenCalls, 1);
      expect(usedLocale, isNull);
      await service.cancelListening();
    });

    test('cancel saat locale dimuat mencegah listen dimulai', () async {
      final gate = Completer<void>();
      var listenCalls = 0;
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
        localesLoader: () async {
          await gate.future;
          return ['id_ID'];
        },
        listenStarter: ({
          required onResult,
          required localeId,
          required cancelOnError,
        }) async {
          listenCalls++;
        },
        stopInvoker: () async {},
        cancelInvoker: () async {},
      );

      await service.initializeWithStatus();
      final start = service.startListening(onResult: (_) {});
      await service.cancelListening();
      gate.complete();
      await start;

      expect(listenCalls, 0);
      expect(service.isListening, isFalse);
      expect(service.latestTranscript, isEmpty);
    });

    test('stop mengembalikan transkrip dan mengabaikan hasil telat', () async {
      void Function(String)? emit;
      var stopCalls = 0;
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
        localesLoader: () async => ['id_ID'],
        listenStarter: ({
          required onResult,
          required localeId,
          required cancelOnError,
        }) async {
          emit = onResult;
        },
        stopInvoker: () async {
          stopCalls++;
        },
        cancelInvoker: () async {},
      );

      await service.initializeWithStatus();
      final received = <String>[];
      await service.startListening(onResult: received.add);
      emit!('beli makan siang 25 ribu');

      final transcript = await service.stopListening();
      expect(transcript, 'beli makan siang 25 ribu');
      expect(stopCalls, 1);
      expect(service.isListening, isFalse);

      emit!('hasil telat yang harus diabaikan');
      expect(received, ['beli makan siang 25 ribu']);
      expect(service.latestTranscript, 'beli makan siang 25 ribu');
    });

    test('error plugin diteruskan ke callback dan menandai berhenti', () async {
      void Function(stt.SpeechRecognitionError)? pluginError;
      final errors = <String?>[];
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async {
          pluginError = onError;
          return true;
        },
        localesLoader: () async => ['id_ID'],
        listenStarter:
            ({
              required onResult,
              required localeId,
              required cancelOnError,
            }) async {},
        stopInvoker: () async {},
        cancelInvoker: () async {},
      );

      await service.initializeWithStatus();
      await service.startListening(onResult: (_) {}, onError: errors.add);

      pluginError?.call(stt.SpeechRecognitionError('error_no_match', true));
      await Future<void>.delayed(Duration.zero);

      expect(errors, ['error_no_match']);
      expect(service.isListening, isFalse);
      expect(
        SpeechService.friendlyErrorMessage('error_no_match'),
        contains('tidak terdeteksi'),
      );
    });

    test('error language_not_supported menjadi pesan ramah Indonesia', () {
      expect(
        SpeechService.friendlyErrorMessage('error_language_not_supported'),
        contains('Bahasa Indonesia'),
      );
      expect(
        SpeechService.friendlyErrorMessage('error_language_unavailable'),
        contains('Bahasa Indonesia'),
      );
      expect(
        SpeechService.friendlyErrorMessage('error_no_match'),
        contains('tidak terdeteksi'),
      );
      expect(
        SpeechService.friendlyErrorMessage('error_permission'),
        contains('izin mikrofon'),
      );
      expect(
        SpeechService.friendlyErrorMessage('error_network_timeout'),
        contains('koneksi'),
      );
      expect(SpeechService.friendlyErrorMessage('error_busy'), isNotEmpty);
      expect(SpeechService.friendlyErrorMessage(null), isNotEmpty);
    });

    test('listenStarter error tidak crash dan memberi error ramah', () async {
      final errors = <String?>[];
      final service = SpeechService.forTesting(
        permissionCheck: () async => true,
        initializer: ({onError, onStatus}) async => true,
        localesLoader: () async => ['id_ID'],
        listenStarter: ({
          required onResult,
          required localeId,
          required cancelOnError,
        }) async {
          throw StateError('gagal memulai');
        },
        stopInvoker: () async {},
        cancelInvoker: () async {},
      );

      await service.initializeWithStatus();
      await service.startListening(onResult: (_) {}, onError: errors.add);

      expect(errors, ['error_start_failed']);
      expect(service.isListening, isFalse);
      expect(
        SpeechService.friendlyErrorMessage(errors.single),
        contains('Gagal memulai'),
      );
    });

    test(
      'cancel menghentikan sesi dan mengabaikan error/hasil telat',
      () async {
        void Function(String)? emit;
        void Function(stt.SpeechRecognitionError)? pluginError;
        final errors = <String?>[];
        var cancelCalls = 0;
        final service = SpeechService.forTesting(
          permissionCheck: () async => true,
          initializer: ({onError, onStatus}) async {
            pluginError = onError;
            return true;
          },
          localesLoader: () async => ['id_ID'],
          listenStarter: ({
            required onResult,
            required localeId,
            required cancelOnError,
          }) async {
            emit = onResult;
          },
          stopInvoker: () async {},
          cancelInvoker: () async {
            cancelCalls++;
          },
        );

        await service.initializeWithStatus();
        await service.startListening(onResult: (_) {}, onError: errors.add);
        await service.cancelListening();

        expect(cancelCalls, 1);
        expect(service.isListening, isFalse);
        emit!('telat');
        pluginError?.call(stt.SpeechRecognitionError('error_no_match', true));
        expect(errors, isEmpty);
      },
    );

    test(
      'dispose membatalkan sesi dan membersihkan state tanpa timer',
      () async {
        var cancelCalls = 0;
        final service = SpeechService.forTesting(
          permissionCheck: () async => true,
          initializer: ({onError, onStatus}) async => true,
          localesLoader: () async => ['id_ID'],
          listenStarter:
              ({
                required onResult,
                required localeId,
                required cancelOnError,
              }) async {},
          stopInvoker: () async {},
          cancelInvoker: () async {
            cancelCalls++;
          },
        );

        await service.initializeWithStatus();
        await service.startListening(onResult: (_) {});
        service.dispose();
        await Future<void>.delayed(Duration.zero);

        expect(cancelCalls, 1);
        expect(service.isListening, isFalse);
        expect(service.latestTranscript, isEmpty);
      },
    );
  });
}
