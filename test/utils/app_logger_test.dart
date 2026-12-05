import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/app_logger.dart';

void main() {
  test('AppLogger menulis level, tag, pesan, dan error ke debugPrint', () {
    final logs = <String>[];
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) logs.add(message);
    };
    AppLogger.enabled = true;
    addTearDown(() {
      AppLogger.enabled = kDebugMode;
      debugPrint = originalDebugPrint;
    });

    AppLogger.error('TEST', 'operasi gagal', StateError('boom'));

    final joined = logs.join('\n');
    expect(joined, contains('[TEST] ERROR operasi gagal'));
    expect(joined, contains('Bad state: boom'));
  });

  test('logger tidak melempar saat sink debugPrint gagal', () {
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      throw StateError('log sink rusak');
    };
    AppLogger.enabled = true;
    addTearDown(() {
      AppLogger.enabled = kDebugMode;
      debugPrint = originalDebugPrint;
    });

    expect(
      () => AppLogger.error(
        'TEST',
        'operasi gagal',
        StateError('boom'),
        StackTrace.current,
      ),
      returnsNormally,
    );
  });
}
