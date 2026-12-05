import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/single_flight_guard.dart';

void main() {
  group('SingleFlightExecutor', () {
    test(
      'panggilan paralel dengan operationKey sama menjalankan aksi sekali',
      () async {
        final executor = SingleFlightExecutor();
        final gate = Completer<void>();
        var calls = 0;

        Future<String> action() async {
          calls++;
          await gate.future;
          return 'ok';
        }

        final first = executor.run(operationKey: 'simpan', action: action);
        final second = executor.run(operationKey: 'simpan', action: action);

        expect(calls, 1);
        expect(executor.isInFlight('simpan'), isTrue);

        gate.complete();
        expect(await Future.wait([first, second]), ['ok', 'ok']);
        expect(calls, 1);
        expect(executor.isInFlight('simpan'), isFalse);
      },
    );

    test(
      'kegagalan tidak mengunci key; panggilan berikutnya boleh retry',
      () async {
        final executor = SingleFlightExecutor();
        var calls = 0;

        Future<int> failing() async {
          calls++;
          throw StateError('gagal');
        }

        await expectLater(
          executor.run(operationKey: 'retry', action: failing),
          throwsStateError,
        );
        expect(executor.isInFlight('retry'), isFalse);

        final result = await executor.run(
          operationKey: 'retry',
          action: () async {
            calls++;
            return 7;
          },
        );

        expect(result, 7);
        expect(calls, 2);
      },
    );
  });

  group('IdempotencyGuard', () {
    test(
      'sukses menandai completed dan panggilan ulang menjadi no-op',
      () async {
        final guard = IdempotencyGuard();
        var calls = 0;

        final first = await guard.run<int>(
          idempotencyKey: 'tx-1',
          action: () async => ++calls,
        );
        final second = await guard.run<int>(
          idempotencyKey: 'tx-1',
          action: () async => ++calls,
        );

        expect(first, 1);
        expect(second, isNull);
        expect(calls, 1);
        expect(guard.isCompleted('tx-1'), isTrue);
        expect(guard.isInFlight('tx-1'), isFalse);
      },
    );

    test('kegagalan tidak menandai completed dan boleh retry', () async {
      final guard = IdempotencyGuard();
      var calls = 0;

      await expectLater(
        guard.run<int>(
          idempotencyKey: 'tx-retry',
          action: () async {
            calls++;
            throw StateError('gagal');
          },
        ),
        throwsStateError,
      );

      expect(guard.isCompleted('tx-retry'), isFalse);
      expect(guard.isInFlight('tx-retry'), isFalse);

      final result = await guard.run<int>(
        idempotencyKey: 'tx-retry',
        action: () async {
          calls++;
          return 99;
        },
      );

      expect(result, 99);
      expect(calls, 2);
      expect(guard.isCompleted('tx-retry'), isTrue);
    });

    test(
      'panggilan paralel dengan key sama memakai future yang sama',
      () async {
        final guard = IdempotencyGuard();
        final gate = Completer<void>();
        var calls = 0;

        Future<int> action() async {
          calls++;
          await gate.future;
          return 5;
        }

        final first = guard.run<int>(
          idempotencyKey: 'parallel',
          action: action,
        );
        final second = guard.run<int>(
          idempotencyKey: 'parallel',
          action: action,
        );

        expect(calls, 1);
        expect(guard.isInFlight('parallel'), isTrue);

        gate.complete();
        expect(await Future.wait([first, second]), [5, 5]);
        expect(calls, 1);
      },
    );

    test('completed kedaluwarsa sesuai TTL dan cache dibatasi LRU', () async {
      var now = DateTime(2026, 12, 5);
      final guard = IdempotencyGuard(
        ttl: const Duration(seconds: 5),
        maxCompletedEntries: 2,
        clock: () => now,
      );

      expect(
        await guard.run<int>(idempotencyKey: 'a', action: () async => 1),
        1,
      );
      expect(guard.isCompleted('a'), isTrue);

      now = now.add(const Duration(seconds: 6));
      expect(guard.isCompleted('a'), isFalse);

      expect(
        await guard.run<int>(idempotencyKey: 'b', action: () async => 2),
        2,
      );
      expect(
        await guard.run<int>(idempotencyKey: 'c', action: () async => 3),
        3,
      );
      expect(guard.isCompleted('c'), isTrue);
      expect(
        await guard.run<int>(idempotencyKey: 'd', action: () async => 4),
        4,
      );
      expect(guard.isCompleted('b'), isFalse);
      expect(guard.isCompleted('c'), isTrue);
      expect(guard.isCompleted('d'), isTrue);
    });
  });

  test('runSingleFlight top-level mencegah aksi paralel', () async {
    final gate = Completer<void>();
    var calls = 0;

    Future<void> action() async {
      calls++;
      await gate.future;
    }

    final first = runSingleFlight<void>(
      operationKey: 'global-test',
      action: action,
    );
    final second = runSingleFlight<void>(
      operationKey: 'global-test',
      action: action,
    );

    expect(calls, 1);
    gate.complete();
    await Future.wait([first, second]);
    expect(calls, 1);
  });
}
