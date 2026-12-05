import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/services/speech_service.dart';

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
}
