import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/hive_service.dart';

import '../helpers/fake_hive_service.dart';

class _TrackingExpenseProvider extends ExpenseProvider {
  int addedListeners = 0;
  int removedListeners = 0;

  _TrackingExpenseProvider(HiveService hiveService)
    : super(hiveService: hiveService, syncRecentWidget: false);

  @override
  void addListener(VoidCallback listener) {
    addedListeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    removedListeners++;
    super.removeListener(listener);
  }
}

void main() {
  group('Lifecycle listener Batch 7', () {
    test('dispose AnalysisProvider dan BudgetProvider melepas listener', () {
      final hive = FakeHiveService();
      final expense = _TrackingExpenseProvider(hive);
      final analysis = AnalysisProvider(expenseProvider: expense);
      final budget = BudgetProvider(
        hiveService: hive,
        expenseProvider: expense,
      );

      analysis.dispose();
      budget.dispose();

      expect(expense.addedListeners, 2);
      expect(expense.removedListeners, 2);
      expect(() => expense.loadExpenses(), returnsNormally);
    });
  });

  group('Status izin notifikasi', () {
    test('toggle tetap ON walau izin ditolak dan warning aktif', () async {
      final hive = FakeHiveService();
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => false,
      );

      await settings.refreshNotificationPermission();
      await settings.setBudgetAlertsEnabled(true);

      expect(hive.getSetting('budget_alerts_enabled', false), isTrue);
      expect(settings.budgetAlertsEnabled, isTrue);
      expect(settings.hasNotificationPermission, isFalse);
      expect(settings.notificationWarningReason, contains('Izin'));
      expect(settings.hasActiveNotification, isTrue);
    });
  });
}
