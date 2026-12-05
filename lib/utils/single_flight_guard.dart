import 'dart:async';
import 'dart:collection';

/// Menjamin aksi dengan [operationKey] yang sama tidak berjalan paralel.
///
/// Panggilan kedua saat aksi pertama masih berjalan akan menerima future yang
/// sama, bukan menjalankan [action] lagi. Setelah aksi selesai (sukses maupun
/// gagal), key dilepas sehingga retry tetap mungkin.
class SingleFlightExecutor {
  final Map<String, Future<dynamic>> _inFlight = {};

  Future<T> run<T>({
    required String operationKey,
    required Future<T> Function() action,
  }) {
    final existing = _inFlight[operationKey];
    if (existing != null) {
      return existing.then<T>((value) => value as T);
    }

    final future = Future<T>.sync(action);
    _inFlight[operationKey] = future;
    return future.whenComplete(() {
      if (identical(_inFlight[operationKey], future)) {
        _inFlight.remove(operationKey);
      }
    });
  }

  bool isInFlight(String operationKey) => _inFlight.containsKey(operationKey);

  void clear() => _inFlight.clear();
}

/// Menyimpan status idempotensi per key: in-flight dan completed.
///
/// Key hanya ditandai completed setelah [action] sukses. Jika aksi gagal atau
/// dibatalkan sebelum dikomit, key dilepas sehingga pengguna dapat mengulang.
/// Cache completed dibatasi TTL dan jumlah entri agar tidak bocor memori.
class IdempotencyGuard {
  final Duration ttl;
  final int maxCompletedEntries;
  final DateTime Function() _clock;

  final LinkedHashMap<String, DateTime> _completed =
      LinkedHashMap<String, DateTime>();
  final Map<String, Future<dynamic>> _inFlight = {};

  IdempotencyGuard({
    this.ttl = const Duration(minutes: 10),
    this.maxCompletedEntries = 256,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  Future<T?> run<T>({
    required String idempotencyKey,
    required Future<T> Function() action,
  }) {
    _pruneCompleted();

    if (_completed.containsKey(idempotencyKey)) {
      return Future<T?>.value(null);
    }

    final existing = _inFlight[idempotencyKey];
    if (existing != null) {
      return existing.then<T?>((value) => value as T?);
    }

    final future = Future<T>.sync(action);
    _inFlight[idempotencyKey] = future;

    return future
        .then<T?>((value) {
          _completed[idempotencyKey] = _clock();
          _trimCompleted();
          return value;
        })
        .whenComplete(() {
          _inFlight.remove(idempotencyKey);
        });
  }

  bool isCompleted(String idempotencyKey) {
    _pruneCompleted();
    return _completed.containsKey(idempotencyKey);
  }

  bool isInFlight(String idempotencyKey) =>
      _inFlight.containsKey(idempotencyKey);

  void reset({String? idempotencyKey}) {
    if (idempotencyKey == null) {
      _completed.clear();
      _inFlight.clear();
    } else {
      _completed.remove(idempotencyKey);
      _inFlight.remove(idempotencyKey);
    }
  }

  void _pruneCompleted() {
    final now = _clock();
    _completed.removeWhere(
      (key, completedAt) => now.difference(completedAt) >= ttl,
    );
  }

  void _trimCompleted() {
    while (_completed.length > maxCompletedEntries) {
      _completed.remove(_completed.keys.first);
    }
  }
}

final SingleFlightExecutor _defaultSingleFlight = SingleFlightExecutor();

/// Versi global dari [SingleFlightExecutor.run] untuk pemanggil yang tidak
/// memiliki instance executor sendiri.
Future<T> runSingleFlight<T>({
  required String operationKey,
  required Future<T> Function() action,
}) {
  return _defaultSingleFlight.run<T>(
    operationKey: operationKey,
    action: action,
  );
}
