import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/ai_gateway_config.dart';
import '../services/hive_service.dart';
import '../services/initial_planner_flow_resolver.dart';
import '../services/notification_service.dart';
import '../utils/app_logger.dart';
import '../main.dart';

class ReminderSetting {
  final int id;
  String label;
  bool isActive;
  TimeOfDay time;

  ReminderSetting({
    required this.id,
    required this.label,
    this.isActive = false,
    this.time = const TimeOfDay(hour: 9, minute: 0),
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'isActive': isActive,
    'hour': time.hour,
    'minute': time.minute,
  };

  factory ReminderSetting.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, int fallback) {
      if (v == null) return fallback;
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString()) ?? fallback;
    }

    bool toBool(dynamic v, bool fallback) {
      if (v == null) return fallback;
      if (v is bool) return v;
      final s = v.toString().toLowerCase().trim();
      if (s == 'true' || s == '1') return true;
      if (s == 'false' || s == '0') return false;
      return fallback;
    }

    return ReminderSetting(
      id: toInt(json['id'], 0),
      label: (json['label'] ?? '').toString(),
      isActive: toBool(json['isActive'], false),
      time: TimeOfDay(
        hour: toInt(json['hour'], 9),
        minute: toInt(json['minute'], 0),
      ),
    );
  }
}

class SettingsProvider with ChangeNotifier {
  final HiveService _hiveService;
  final VoidCallback? onPeriodStartDayChanged;
  final Future<bool> Function() _notificationPermissionCheck;
  final DateTime Function() _clock;
  final bool Function() _hasActiveSubscriptionReminder;

  bool _hasNotificationPermission = true;
  String? _notificationWarningReason;

  late List<ReminderSetting> reminders;

  bool get hasNotificationPermission => _hasNotificationPermission;
  String? get notificationWarningReason => _notificationWarningReason;
  bool get hasActiveNotification =>
      budgetAlertsEnabled ||
      reminders.any((reminder) => reminder.isActive) ||
      _hasActiveSubscriptionReminder();

  SettingsProvider({
    required HiveService hiveService,
    this.onPeriodStartDayChanged,
    Future<bool> Function()? notificationPermissionCheck,
    DateTime Function()? clock,
    bool Function()? hasActiveSubscriptionReminder,
  }) : _hiveService = hiveService,
       _notificationPermissionCheck =
           notificationPermissionCheck ?? NotificationService.hasPermission,
       _clock = clock ?? DateTime.now,
       _hasActiveSubscriptionReminder =
           hasActiveSubscriptionReminder ?? (() => false) {
    _loadSettings();
    unawaited(refreshNotificationPermission());
  }

  Future<void> refreshNotificationPermission() async {
    bool granted;
    try {
      granted = await _notificationPermissionCheck();
    } catch (error) {
      AppLogger.warn('SETTINGS', 'Cek izin notifikasi gagal', error);
      granted = false;
    }
    _hasNotificationPermission = granted;
    _notificationWarningReason =
        granted ? null : 'Izin notifikasi belum diberikan';
    notifyListeners();
  }

  void _setNotificationStatus(bool granted, {String? warning}) {
    _hasNotificationPermission = granted;
    _notificationWarningReason =
        granted ? warning : 'Izin notifikasi belum diberikan';
    notifyListeners();
  }

  void _loadSettings() {
    final rawJson = _hiveService.getSetting<dynamic>('reminders_list', null);
    if (rawJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(rawJson.toString());
        reminders =
            decoded.whereType<Map>().map((item) {
              final map =
                  item is Map<String, dynamic>
                      ? item
                      : Map<String, dynamic>.from(item);
              return ReminderSetting.fromJson(map);
            }).toList();
        return;
      } catch (e) {
        debugPrint("Error loading reminders_list JSON: $e");
      }
    }

    // Check legacy migration
    final hasLegacyData =
        _hiveService.getSetting<dynamic>('rem_101_active', null) != null ||
        _hiveService.getSetting<dynamic>('rem_102_active', null) != null ||
        _hiveService.getSetting<dynamic>('rem_103_active', null) != null;

    if (hasLegacyData) {
      reminders = [
        _getLegacyReminder(101, 'Pagi', 9, 0),
        _getLegacyReminder(102, 'Siang', 13, 0),
        _getLegacyReminder(103, 'Malam', 20, 0),
      ];
      _saveReminders();

      // Cleanup legacy keys
      for (final id in [101, 102, 103]) {
        _hiveService.deleteSetting('rem_${id}_active');
        _hiveService.deleteSetting('rem_${id}_hour');
        _hiveService.deleteSetting('rem_${id}_minute');
      }
    } else {
      // Default 3 presets for new user
      reminders = [
        ReminderSetting(
          id: 101,
          label: 'Pagi',
          isActive: false,
          time: const TimeOfDay(hour: 9, minute: 0),
        ),
        ReminderSetting(
          id: 102,
          label: 'Siang',
          isActive: false,
          time: const TimeOfDay(hour: 13, minute: 0),
        ),
        ReminderSetting(
          id: 103,
          label: 'Malam',
          isActive: false,
          time: const TimeOfDay(hour: 20, minute: 0),
        ),
      ];
      _saveReminders();
    }
  }

  ReminderSetting _getLegacyReminder(int id, String label, int defH, int defM) {
    final isActive = _hiveService.getSetting('rem_${id}_active', false);
    final hour = _hiveService.getSetting('rem_${id}_hour', defH);
    final minute = _hiveService.getSetting('rem_${id}_minute', defM);

    return ReminderSetting(
      id: id,
      label: label,
      isActive: isActive,
      time: TimeOfDay(hour: hour, minute: minute),
    );
  }

  Future<void> _saveReminders() async {
    final encoded = jsonEncode(reminders.map((r) => r.toJson()).toList());
    await _hiveService.setSetting('reminders_list', encoded);
  }

  // --- Onboarding ---
  bool get isFirstTime => _hiveService.getSetting('hasSeenOnboarding', true);

  Future<void> setOnboardingSeen() async {
    await _hiveService.setSetting('hasSeenOnboarding', false);
  }

  // --- Alur Financial Planner Awal ---
  static const String initialPlannerFlowCompletedKey =
      InitialPlannerFlowResolver.completionKey;

  bool get hasCompletedInitialPlannerFlow =>
      _hiveService.getSetting(initialPlannerFlowCompletedKey, false);

  Future<void> markInitialPlannerFlowCompleted() async {
    await _hiveService.setSetting(initialPlannerFlowCompletedKey, true);
    notifyListeners();
  }

  // --- Hide Amount ---
  bool get hideAmount => _hiveService.getSetting('hide_amount', false);

  Future<void> setHideAmount(bool value) async {
    await _hiveService.setSetting('hide_amount', value);
    notifyListeners();
  }

  // --- Budget Alerts ---
  bool get budgetAlertsEnabled =>
      _hiveService.getSetting('budget_alerts_enabled', true);

  Future<void> setBudgetAlertsEnabled(bool value) async {
    await _hiveService.setSetting('budget_alerts_enabled', value);
    if (value) {
      await refreshNotificationPermission();
    } else {
      notifyListeners();
    }
  }

  // --- Period Start Day ---
  int get periodStartDay =>
      _hiveService.getIntSetting('period_start_day', defaultValue: 1);

  Future<void> setPeriodStartDay(int day) async {
    await _hiveService.setSetting('period_start_day', day.clamp(1, 31));
    notifyListeners();
    onPeriodStartDayChanged?.call();
  }

  // --- AI & OCR Controls ---
  static const String _ocrOfflineOnlyKey = 'ocr_offline_only';
  static const String _chatQuotaKey = 'ai_chat_remaining_quota';
  static const String _chatQuotaUpdatedAtKey = 'ai_chat_quota_updated_at';
  static const String _chatQuotaLimitKey = 'ai_chat_quota_limit';
  static const String _chatQuotaPeakKey = 'ai_chat_quota_peak';
  static const String _ocrQuotaKey = 'ai_ocr_remaining_quota';
  static const String _ocrQuotaUpdatedAtKey = 'ai_ocr_quota_updated_at';

  bool get ocrOfflineOnly => _hiveService.getSetting(_ocrOfflineOnlyKey, false);

  Future<void> setOcrOfflineOnly(bool value) async {
    await _hiveService.setSetting(_ocrOfflineOnlyKey, value);
    notifyListeners();
  }

  DateTime? get lastKnownChatQuotaUpdatedAt =>
      _readQuotaDate(_chatQuotaUpdatedAtKey);

  int? get lastKnownChatQuota =>
      _readSameDayQuota(_chatQuotaKey, _chatQuotaUpdatedAtKey);

  int? get lastKnownChatQuotaLimit =>
      _readSameDayPositiveInt(_chatQuotaLimitKey, _chatQuotaUpdatedAtKey);

  /// Acuan batas maksimum harian untuk rasio grafik kuota chat.
  ///
  /// Mengembalikan `null` jika kuota hari ini belum diketahui.
  int? get chatQuotaReferenceMax {
    final remaining = lastKnownChatQuota;
    if (remaining == null) return null;
    final limit = lastKnownChatQuotaLimit;
    if (limit != null) {
      return math.max(limit, remaining);
    }
    final peak = _readSameDayPositiveInt(
      _chatQuotaPeakKey,
      _chatQuotaUpdatedAtKey,
    );
    return math.max(
      AiGatewayConfig.defaultDailyChatQuota,
      math.max(peak ?? 0, remaining),
    );
  }

  DateTime? get lastKnownOcrQuotaUpdatedAt =>
      _readQuotaDate(_ocrQuotaUpdatedAtKey);

  int? get lastKnownOcrQuota =>
      _readSameDayQuota(_ocrQuotaKey, _ocrQuotaUpdatedAtKey);

  Future<void> recordChatQuota(
    int remainingQuota, {
    int? quotaLimit,
    DateTime? at,
  }) async {
    if (remainingQuota < 0) return;
    final effectiveTime = at ?? _clock();
    final sameDayExisting = _isSameDayAsStored(
      _chatQuotaUpdatedAtKey,
      effectiveTime,
    );
    final existingPeak =
        sameDayExisting ? _readPositiveInt(_chatQuotaPeakKey) : null;
    final candidatePeak =
        remainingQuota > 0 ? remainingQuota + 1 : remainingQuota;
    final nextPeak = math.max(existingPeak ?? 0, candidatePeak);

    try {
      await _hiveService.setSetting(_chatQuotaKey, remainingQuota);
      await _hiveService.setSetting(
        _chatQuotaUpdatedAtKey,
        effectiveTime.toIso8601String(),
      );
      if (nextPeak > 0) {
        await _hiveService.setSetting(_chatQuotaPeakKey, nextPeak);
      } else if (!sameDayExisting) {
        await _hiveService.deleteSetting(_chatQuotaPeakKey);
      }
      if (quotaLimit != null && quotaLimit > 0) {
        await _hiveService.setSetting(_chatQuotaLimitKey, quotaLimit);
      } else if (!sameDayExisting) {
        await _hiveService.deleteSetting(_chatQuotaLimitKey);
      }
      notifyListeners();
    } catch (error) {
      AppLogger.warn('SETTINGS', 'Gagal menyimpan sisa kuota AI', error);
    }
  }

  Future<void> recordOcrQuota(int remainingQuota, {DateTime? at}) =>
      _recordQuota(
        quotaKey: _ocrQuotaKey,
        updatedAtKey: _ocrQuotaUpdatedAtKey,
        remainingQuota: remainingQuota,
        at: at,
      );

  DateTime? _readQuotaDate(String updatedAtKey) {
    final raw = _hiveService.getSetting<dynamic>(updatedAtKey, null);
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  bool _isSameDayAsStored(String updatedAtKey, DateTime reference) {
    final updatedAt = _readQuotaDate(updatedAtKey);
    if (updatedAt == null) return false;
    return updatedAt.year == reference.year &&
        updatedAt.month == reference.month &&
        updatedAt.day == reference.day;
  }

  int? _readPositiveInt(String key) {
    final raw = _hiveService.getSetting<dynamic>(key, null);
    if (raw is int && raw > 0) return raw;
    if (raw is num && raw.isFinite && raw > 0) return raw.toInt();
    return null;
  }

  int? _readSameDayPositiveInt(String valueKey, String updatedAtKey) {
    if (!_isSameDayAsStored(updatedAtKey, _clock())) return null;
    return _readPositiveInt(valueKey);
  }

  int? _readSameDayQuota(String quotaKey, String updatedAtKey) {
    final updatedAt = _readQuotaDate(updatedAtKey);
    if (updatedAt == null) return null;
    final now = _clock();
    final sameDay =
        updatedAt.year == now.year &&
        updatedAt.month == now.month &&
        updatedAt.day == now.day;
    if (!sameDay) return null;
    final rawQuota = _hiveService.getSetting<dynamic>(quotaKey, null);
    if (rawQuota is int && rawQuota >= 0) return rawQuota;
    if (rawQuota is num && rawQuota.isFinite && rawQuota >= 0) {
      return rawQuota.toInt();
    }
    return null;
  }

  Future<void> _recordQuota({
    required String quotaKey,
    required String updatedAtKey,
    required int remainingQuota,
    DateTime? at,
  }) async {
    if (remainingQuota < 0) return;
    final timestamp = (at ?? _clock()).toIso8601String();
    try {
      await _hiveService.setSetting(quotaKey, remainingQuota);
      await _hiveService.setSetting(updatedAtKey, timestamp);
      notifyListeners();
    } catch (error) {
      AppLogger.warn('SETTINGS', 'Gagal menyimpan sisa kuota AI', error);
    }
  }

  Future<void> addReminder(String label, TimeOfDay time) async {
    int maxId = 103;
    for (final r in reminders) {
      if (r.id > maxId) maxId = r.id;
    }
    final newId = maxId + 1;

    final newRem = ReminderSetting(
      id: newId,
      label: label.trim(),
      isActive: true,
      time: time,
    );

    reminders.add(newRem);
    notifyListeners();
    await _saveReminders();

    final hasPerm = await NotificationService.requestAndCheckPermission();
    _setNotificationStatus(hasPerm);
    if (!hasPerm) {
      _showSnackBar(
        'Izin notifikasi belum diberikan. Pengingat dibuat tanpa notifikasi aktif.',
      );
      return;
    }

    final exactAlarmGranted =
        await NotificationService.requestExactAlarmPermission();
    if (!exactAlarmGranted && Platform.isAndroid) {
      _showSnackBar(
        'Izin Alarm Eksak ditolak. Notifikasi mungkin telat muncul karena mode hemat baterai Android 14+.',
      );
    }

    final result = await NotificationService.scheduleDaily(
      id: newId,
      title: 'Ingat Catat Pengeluaran!',
      body: 'Yuk, catat transaksi kamu sekarang agar tetap terkontrol.',
      time: time,
    );

    if (!result.isSuccess) {
      _setNotificationStatus(true, warning: result.message);
      _showSnackBar(result.message);
    } else {
      _setNotificationStatus(true);
      final h = time.hour.toString().padLeft(2, '0');
      final m = time.minute.toString().padLeft(2, '0');
      _showSnackBar(
        'Notifikasi ${newRem.label} aktif — akan muncul setiap jam $h:$m',
      );
    }
  }

  Future<void> deleteReminder(int id) async {
    final index = reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;

    final deleted = reminders.removeAt(index);
    notifyListeners();
    await _saveReminders();

    await NotificationService.cancelReminder(id);
    _showSnackBar('Pengingat "${deleted.label}" berhasil dihapus');
  }

  Future<void> updateReminder(
    int id,
    bool isActive,
    TimeOfDay newTime, {
    String? newLabel,
  }) async {
    final index = reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;

    // Optimistic UI
    reminders[index].isActive = isActive;
    reminders[index].time = newTime;
    if (newLabel != null && newLabel.trim().isNotEmpty) {
      reminders[index].label = newLabel.trim();
    }
    notifyListeners();

    // Persist full list to Hive
    await _saveReminders();

    // Update notification
    if (isActive) {
      final hasPerm = await NotificationService.requestAndCheckPermission();
      _setNotificationStatus(hasPerm);
      if (!hasPerm) {
        _showSnackBar(
          'Izin notifikasi belum diberikan. Buka Pengaturan > Notifikasi > Money Tracker untuk mengaktifkan.',
        );
        return;
      }

      final exactAlarmGranted =
          await NotificationService.requestExactAlarmPermission();
      if (!exactAlarmGranted && Platform.isAndroid) {
        _showSnackBar(
          'Izin Alarm Eksak ditolak. Notifikasi mungkin telat muncul karena mode hemat baterai Android 14+.',
        );
      }

      final result = await NotificationService.scheduleDaily(
        id: id,
        title: 'Ingat Catat Pengeluaran!',
        body: 'Yuk, catat transaksi kamu sekarang agar tetap terkontrol.',
        time: newTime,
      );

      if (!result.isSuccess) {
        _setNotificationStatus(true, warning: result.message);
        _showSnackBar(result.message);
      } else {
        _setNotificationStatus(true);
        final label = reminders[index].label;
        final h = newTime.hour.toString().padLeft(2, '0');
        final m = newTime.minute.toString().padLeft(2, '0');
        _showSnackBar('Notifikasi $label aktif — akan muncul setiap jam $h:$m');
      }
    } else {
      await NotificationService.cancelReminder(id);
      final label = reminders[index].label;
      _showSnackBar('Notifikasi $label dinonaktifkan');
    }
  }

  void _showSnackBar(String message) {
    final ctx = navigatorKey.currentContext;
    if (ctx != null && ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> rescheduleAll() async {
    final hasPerm = await NotificationService.hasPermission();
    _setNotificationStatus(hasPerm);
    if (!hasPerm) return;

    // Batalkan semua reminder notifikasi (ID 100-199) saja
    // JANGAN pakai cancelAll() karena itu akan membatalkan budget alerts juga
    for (final rem in reminders) {
      await NotificationService.cancelReminder(rem.id);
    }

    // Delay singkat untuk memastikan cancellation selesai
    await Future.delayed(const Duration(milliseconds: 100));

    // Jadwalkan ulang hanya yang aktif
    for (final rem in reminders) {
      if (rem.isActive) {
        await NotificationService.scheduleDaily(
          id: rem.id,
          title: 'Ingat Catat Pengeluaran!',
          body: 'Yuk, catat transaksi kamu sekarang agar tetap terkontrol.',
          time: rem.time,
        );
      }
    }
  }
}
