/// Waktu yang bisa dipatok agar hasil pengujian deterministik.
///
/// Dipakai lewat injeksi `now` pada service, bukan dengan mengubah jam sistem.
class FixedClock {
  final DateTime value;

  const FixedClock(this.value);

  DateTime call() => value;
}
