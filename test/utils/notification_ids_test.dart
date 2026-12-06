import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/notification_ids.dart';

void main() {
  test('reminder dan budget alert berada di namespace terpisah', () {
    expect(NotificationIds.reminderId(1), 1001);
    expect(NotificationIds.reminderId(999), 1999);
    expect(NotificationIds.isReminderId(1001), isTrue);
    expect(NotificationIds.isBudgetAlertId(1001), isFalse);
  });

  test('budget alert stabil dan berada di rentang 2000..2999', () {
    final first = NotificationIds.budgetAlertId('budget-makanan');
    final second = NotificationIds.budgetAlertId('budget-transportasi');

    expect(first, inInclusiveRange(2000, 2999));
    expect(second, inInclusiveRange(2000, 2999));
    expect(NotificationIds.budgetAlertId('budget-makanan'), first);
    expect(first, isNot(second));
  });

  test('pembersihan legacy tidak pernah menyentuh ID 200+', () {
    expect(NotificationIds.legacyReminderId(1), 101);
    expect(NotificationIds.legacyReminderId(101), 101);
    expect(NotificationIds.legacyReminderId(1001), isNull);
    expect(NotificationIds.legacyReminderId(201), isNull);
    expect(NotificationIds.legacyReminderId(2001), isNull);
  });

  test('ID budget lama dinormalisasi ke namespace baru', () {
    expect(NotificationIds.resolveBudgetAlertId(2001), 2001);
    final legacy = NotificationIds.resolveBudgetAlertId(200);
    expect(legacy, inInclusiveRange(2000, 2999));
  });

  test('ID pengingat langganan stabil di 3000..3999', () {
    final hMinus3 = NotificationIds.subscriptionReminderId(
      'netflix',
      onDueDate: false,
    );
    final due = NotificationIds.subscriptionReminderId(
      'netflix',
      onDueDate: true,
    );

    expect(hMinus3, inInclusiveRange(3000, 3999));
    expect(due, inInclusiveRange(3000, 3999));
    expect(due, isNot(hMinus3));
    expect(
      NotificationIds.subscriptionReminderId('netflix', onDueDate: false),
      hMinus3,
    );
    expect(NotificationIds.isSubscriptionReminderId(due), isTrue);
    expect(NotificationIds.isBudgetAlertId(due), isFalse);
  });
}
