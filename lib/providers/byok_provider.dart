import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/byok_config.dart';
import '../services/byok_storage_service.dart';
import '../utils/app_logger.dart';

typedef ByokVerifier = Future<ByokVerifyResult> Function(ByokConfig config);

/// State BYOK untuk UI dan layanan gateway.
///
/// API key tidak pernah ditulis ke log. [config] aman dibaca kapan saja oleh
/// `GatewayAiService`/`GatewayOcrService` lewat closure DI.
class ByokProvider extends ChangeNotifier {
  ByokProvider({required ByokStorageService storage, ByokVerifier? verifier})
    : _storage = storage,
      _verifier = verifier {
    unawaited(load());
  }

  final ByokStorageService _storage;
  final ByokVerifier? _verifier;

  ByokConfig _config = ByokConfig.none;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isVerifying = false;
  String? _errorMessage;
  ByokVerifyResult? _verifyResult;
  bool _disposed = false;

  ByokConfig get config => _config;
  bool get isActive => _config.isActive;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isVerifying => _isVerifying;
  String? get errorMessage => _errorMessage;
  ByokVerifyResult? get verifyResult => _verifyResult;

  String get statusLabel =>
      _config.isActive ? _config.displayName : 'Default Aplikasi';

  Future<void> load() async {
    _isLoading = true;
    _notify();
    final loaded = await _storage.load();
    if (_disposed) return;
    _config = loaded;
    _isLoading = false;
    if (loaded.isActive) {
      AppLogger.info(
        'BYOK',
        'Konfigurasi aktif provider=${loaded.provider.name} '
            'model=${loaded.customModel.isEmpty ? "default" : loaded.customModel}',
      );
    }
    _notify();
  }

  Future<bool> save(ByokConfig config) async {
    final normalized = ByokConfig(
      provider: config.provider,
      apiKey: config.apiKey.trim(),
      customModel: config.customModel.trim(),
    );
    _isSaving = true;
    _errorMessage = null;
    _verifyResult = null;
    _notify();
    try {
      await _storage.save(normalized);
      if (_disposed) return false;
      _config = normalized.isActive ? normalized : ByokConfig.none;
      _isSaving = false;
      AppLogger.info(
        'BYOK',
        'Konfigurasi disimpan provider=${_config.provider.name}',
      );
      _notify();
      return true;
    } catch (error, stackTrace) {
      if (_disposed) return false;
      _isSaving = false;
      _errorMessage = 'Kunci gagal disimpan. Coba lagi.';
      AppLogger.error('BYOK', 'Gagal menyimpan konfigurasi', error, stackTrace);
      _notify();
      return false;
    }
  }

  Future<bool> clear() async {
    _isSaving = true;
    _errorMessage = null;
    _verifyResult = null;
    _notify();
    try {
      await _storage.clear();
      if (_disposed) return false;
      _config = ByokConfig.none;
      _isSaving = false;
      AppLogger.info('BYOK', 'Konfigurasi dihapus');
      _notify();
      return true;
    } catch (error, stackTrace) {
      if (_disposed) return false;
      _isSaving = false;
      _errorMessage = 'Kunci gagal dihapus. Coba lagi.';
      AppLogger.error('BYOK', 'Gagal menghapus konfigurasi', error, stackTrace);
      _notify();
      return false;
    }
  }

  Future<void> verify(ByokConfig config) async {
    final verifier = _verifier;
    if (verifier == null) {
      _verifyResult = const ByokVerifyResult(
        valid: false,
        message: 'Verifikasi kunci belum tersedia.',
      );
      _notify();
      return;
    }
    _isVerifying = true;
    _verifyResult = null;
    _notify();
    try {
      final result = await verifier(config);
      if (_disposed) return;
      _verifyResult = result;
    } catch (error, stackTrace) {
      if (_disposed) return;
      _verifyResult = const ByokVerifyResult(
        valid: false,
        message:
            'Kunci tidak bisa diverifikasi. Periksa koneksi lalu coba lagi.',
      );
      AppLogger.warn('BYOK', 'Verifikasi kunci gagal', error);
      AppLogger.debug('BYOK', stackTrace.toString());
    } finally {
      if (!_disposed) {
        _isVerifying = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
