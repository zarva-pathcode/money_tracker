import 'package:flutter/foundation.dart';

/// Logger debug terpusat untuk seluruh fitur.
///
/// Log hanya tampil di debug console (`kDebugMode`). Jangan pernah mengirim
/// token, header, nominal transaksi, isi catatan, atau isi struk ke logger;
/// cukup nama operasi, tipe error, kode, dan panjang data.
class AppLogger {
  static bool enabled = kDebugMode;

  static void debug(String tag, String message, [Object? error]) {
    _write('DEBUG', tag, message, error);
  }

  static void info(String tag, String message, [Object? error]) {
    _write('INFO', tag, message, error);
  }

  static void warn(String tag, String message, [Object? error]) {
    _write('WARN', tag, message, error);
  }

  static void error(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    _write('ERROR', tag, message, error);
    if (enabled && stackTrace != null) {
      _safePrint(_prefix('ERROR', tag) + stackTrace.toString());
    }
  }

  static void _write(
    String level,
    String tag,
    String message, [
    Object? error,
  ]) {
    if (!enabled) return;
    final suffix = error == null ? '' : ' | ${_short(error.toString())}';
    _safePrint('${_prefix(level, tag)}$message$suffix');
  }

  static void _safePrint(String line) {
    try {
      debugPrint(line);
    } catch (_) {
      // Logging tidak boleh mengganggu alur aplikasi.
    }
  }

  static String _prefix(String level, String tag) {
    final time = DateTime.now().toIso8601String();
    return '$time [$tag] $level ';
  }

  static String _short(String value) {
    final singleLine = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return singleLine.length <= 300
        ? singleLine
        : '${singleLine.substring(0, 300)}...';
  }
}
