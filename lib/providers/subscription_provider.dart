import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/subscription.dart';
import '../services/hive_service.dart';
import '../services/subscription_reminder_service.dart';
import '../services/subscription_service.dart';
import '../utils/app_logger.dart';

/// State langganan rutin: data tersimpan, kandidat, dan pengingat.
class SubscriptionProvider extends ChangeNotifier {
  final HiveService _hiveService;
  final SubscriptionReminderService _reminderService;
  final DateTime Function() _clock;

  List<Subscription> _subscriptions = [];
  List<SubscriptionCandidate> _candidates = [];
  bool _isLoading = false;
  String? _lastError;

  SubscriptionProvider({
    required HiveService hiveService,
    required SubscriptionReminderService reminderService,
    DateTime Function()? clock,
  }) : _hiveService = hiveService,
       _reminderService = reminderService,
       _clock = clock ?? DateTime.now;

  List<Subscription> get subscriptions => List.unmodifiable(_subscriptions);

  List<Subscription> get activeSubscriptions =>
      _subscriptions
          .where((sub) => sub.isActive && sub.isConfirmed && !sub.isIgnored)
          .toList();

  List<SubscriptionCandidate> get candidates => List.unmodifiable(_candidates);

  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  bool get hasActiveReminders =>
      activeSubscriptions.any((sub) => sub.reminderEnabled);

  Future<void> load() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final raw = _hiveService.getAllSubscriptions();
      _subscriptions =
          raw.values
              .map((map) => Subscription.fromMap(map, now: _clock()))
              .toList();
      _candidates = [];
      await _syncReminders();
    } catch (error, stackTrace) {
      _lastError = error.toString();
      AppLogger.warn('SUBSCRIPTION', 'Gagal memuat langganan', error);
      AppLogger.debug('SUBSCRIPTION', stackTrace.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> add(Subscription subscription) async {
    final snapshot = List<Subscription>.from(_subscriptions);
    final index = _subscriptions.indexWhere(
      (item) => item.key == subscription.key,
    );
    if (index >= 0) {
      _subscriptions[index] = subscription;
    } else {
      _subscriptions.add(subscription);
    }
    try {
      await _hiveService.saveSubscription(
        subscription.key,
        subscription.toMap(),
      );
    } catch (error) {
      _subscriptions = snapshot;
      notifyListeners();
      rethrow;
    }
    await _syncReminders();
    notifyListeners();
  }

  Future<void> update(Subscription subscription) => add(subscription);

  Future<void> delete(String key) async {
    final snapshot = List<Subscription>.from(_subscriptions);
    _subscriptions.removeWhere((item) => item.key == key);
    try {
      await _hiveService.deleteSubscription(key);
    } catch (error) {
      _subscriptions = snapshot;
      notifyListeners();
      rethrow;
    }
    _candidates.removeWhere((candidate) => candidate.key == key);
    await _syncReminders();
    notifyListeners();
  }

  Future<void> setActive(String key, bool isActive) async {
    final current = _find(key);
    if (current == null) return;
    await update(current.copyWith(isActive: isActive));
  }

  Future<void> markPaid(String key, {DateTime? paidAt}) async {
    final current = _find(key);
    if (current == null) return;
    final paid = paidAt ?? _clock();
    final advanced = SubscriptionService.advanceAfterPayment(
      current,
      now: paid,
    );
    await update(advanced.copyWith(lastPaidAt: paid));
  }

  Future<void> refreshCandidates(List<Expense> expenses) async {
    final blocking =
        _subscriptions
            .where((sub) => sub.isConfirmed || sub.isIgnored)
            .toList();
    final detected = SubscriptionService.detectCandidates(expenses, blocking);
    final merged = <String, SubscriptionCandidate>{};

    for (final legacy in _subscriptions.where(
      (sub) => !sub.isConfirmed && !sub.isIgnored,
    )) {
      merged[legacy.key] = _candidateFromLegacy(legacy);
    }
    for (final candidate in detected) {
      merged.putIfAbsent(candidate.key, () => candidate);
    }

    _candidates =
        merged.values.toList()
          ..sort((a, b) => a.suggestedDueDate.compareTo(b.suggestedDueDate));
    notifyListeners();
  }

  Future<void> ignoreCandidate(String key) async {
    SubscriptionCandidate? candidate;
    for (final item in _candidates) {
      if (item.key == key) {
        candidate = item;
        break;
      }
    }
    if (candidate == null) return;

    final ignored = candidate.toSubscription().copyWith(
      isActive: false,
      isConfirmed: false,
      isIgnored: true,
      reminderEnabled: false,
    );
    await add(ignored);
    _candidates.removeWhere((item) => item.key == key);
    notifyListeners();
  }

  Subscription? _find(String key) {
    for (final item in _subscriptions) {
      if (item.key == key) return item;
    }
    return null;
  }

  SubscriptionCandidate _candidateFromLegacy(Subscription sub) {
    return SubscriptionCandidate(
      key: sub.key,
      title: sub.title,
      category: sub.category,
      amount: sub.amount,
      suggestedDueDate: sub.nextDueDate,
      anchorDay: sub.anchorDay,
      occurrences: 1,
      lastSeen: sub.lastPaidAt ?? sub.nextDueDate,
    );
  }

  Future<void> _syncReminders() async {
    try {
      await _reminderService.sync(_subscriptions);
    } catch (error, stackTrace) {
      AppLogger.warn(
        'SUBSCRIPTION',
        'Gagal menyinkronkan pengingat langganan',
        error,
      );
      AppLogger.debug('SUBSCRIPTION', stackTrace.toString());
    }
  }
}
