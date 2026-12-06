/// Frekuensi tagihan langganan yang didukung.
enum SubscriptionFrequency { monthly, yearly }

/// Asal data langganan.
enum SubscriptionSource { manual, detected }

/// Satu langganan rutin yang sudah tersimpan di perangkat.
///
/// [key] stabil dan dipakai sebagai key box Hive. Mengubah [title] tidak
/// mengubah [key]; pencocokan duplikat memakai judul ternormalisasi.
class Subscription {
  final String key;
  final String title;
  final String category;
  final double amount;
  final SubscriptionFrequency frequency;
  final DateTime nextDueDate;
  final int anchorDay;
  final int anchorMonth;
  final bool reminderEnabled;
  final bool isActive;
  final bool isConfirmed;
  final bool isIgnored;
  final SubscriptionSource source;
  final DateTime? lastPaidAt;

  const Subscription({
    required this.key,
    required this.title,
    required this.category,
    required this.amount,
    required this.frequency,
    required this.nextDueDate,
    required this.anchorDay,
    required this.anchorMonth,
    this.reminderEnabled = true,
    this.isActive = true,
    this.isConfirmed = true,
    this.isIgnored = false,
    this.source = SubscriptionSource.manual,
    this.lastPaidAt,
  });

  Subscription copyWith({
    String? key,
    String? title,
    String? category,
    double? amount,
    SubscriptionFrequency? frequency,
    DateTime? nextDueDate,
    int? anchorDay,
    int? anchorMonth,
    bool? reminderEnabled,
    bool? isActive,
    bool? isConfirmed,
    bool? isIgnored,
    SubscriptionSource? source,
    DateTime? lastPaidAt,
  }) {
    return Subscription(
      key: key ?? this.key,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      frequency: frequency ?? this.frequency,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      anchorDay: anchorDay ?? this.anchorDay,
      anchorMonth: anchorMonth ?? this.anchorMonth,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      isActive: isActive ?? this.isActive,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      isIgnored: isIgnored ?? this.isIgnored,
      source: source ?? this.source,
      lastPaidAt: lastPaidAt ?? this.lastPaidAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'key': key,
    'title': title,
    'category': category,
    'amount': amount,
    'dayOfMonth': anchorDay,
    'frequency': frequency.name,
    'nextDueDate': nextDueDate.toIso8601String(),
    'anchorDay': anchorDay,
    'anchorMonth': anchorMonth,
    'reminderEnabled': reminderEnabled,
    'isActive': isActive,
    'isConfirmed': isConfirmed,
    'isIgnored': isIgnored,
    'source': source.name,
    if (lastPaidAt != null) 'lastPaidAt': lastPaidAt!.toIso8601String(),
  };

  factory Subscription.fromMap(Map<String, dynamic> map, {DateTime? now}) {
    final title = (map['title'] ?? '').toString();
    final legacyAutoDetected = _toBool(map['isAutoDetected'], false);
    final fallbackNow = now ?? DateTime.now();
    final anchorDay = _toInt(
      map['anchorDay'],
      _toInt(map['dayOfMonth'], 1),
    ).clamp(1, 31);
    final rawNextDue = DateTime.tryParse((map['nextDueDate'] ?? '').toString());
    final nextDueDate = rawNextDue ?? _legacyNextDue(anchorDay, fallbackNow);

    return Subscription(
      key: (map['key'] ?? _fallbackKey(title)).toString(),
      title: title,
      category: (map['category'] ?? '').toString(),
      amount: _toDouble(map['amount']),
      frequency: _parseFrequency(map['frequency']),
      nextDueDate: nextDueDate,
      anchorDay: anchorDay,
      anchorMonth: _toInt(map['anchorMonth'], nextDueDate.month).clamp(1, 12),
      reminderEnabled: _toBool(map['reminderEnabled'], false),
      isActive: _toBool(map['isActive'], true),
      isConfirmed: _toBool(map['isConfirmed'], !legacyAutoDetected),
      isIgnored: _toBool(map['isIgnored'], false),
      source: _parseSource(map['source'], legacyAutoDetected),
      lastPaidAt: DateTime.tryParse((map['lastPaidAt'] ?? '').toString()),
    );
  }

  static String _fallbackKey(String title) => title.toLowerCase().trim();

  static SubscriptionFrequency _parseFrequency(dynamic value) {
    return switch (value?.toString().toLowerCase().trim()) {
      'yearly' => SubscriptionFrequency.yearly,
      _ => SubscriptionFrequency.monthly,
    };
  }

  static SubscriptionSource _parseSource(dynamic value, bool legacyAuto) {
    if (legacyAuto) return SubscriptionSource.detected;
    return switch (value?.toString().toLowerCase().trim()) {
      'detected' => SubscriptionSource.detected,
      _ => SubscriptionSource.manual,
    };
  }

  static DateTime _legacyNextDue(int anchorDay, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = anchorDay.clamp(1, DateTime(now.year, now.month + 1, 0).day);
    final candidate = DateTime(now.year, now.month, day);
    if (!candidate.isBefore(today)) return candidate;

    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final nextDay = anchorDay.clamp(
      1,
      DateTime(nextMonth.year, nextMonth.month + 1, 0).day,
    );
    return DateTime(nextMonth.year, nextMonth.month, nextDay);
  }

  static int _toInt(dynamic value, int fallback) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  static double _toDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  static bool _toBool(dynamic value, bool fallback) {
    if (value == null) return fallback;
    if (value is bool) return value;
    final text = value.toString().toLowerCase().trim();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return fallback;
  }
}

/// Kandidat langganan yang belum dikonfirmasi.
class SubscriptionCandidate {
  final String key;
  final String title;
  final String category;
  final double amount;
  final DateTime suggestedDueDate;
  final int anchorDay;
  final int occurrences;
  final DateTime lastSeen;
  final bool hasAmountVariation;

  SubscriptionCandidate({
    required this.key,
    required this.title,
    required this.category,
    required this.amount,
    required this.suggestedDueDate,
    required this.occurrences,
    required this.lastSeen,
    int? anchorDay,
    this.hasAmountVariation = false,
  }) : anchorDay = anchorDay ?? suggestedDueDate.day;

  Subscription toSubscription() {
    return Subscription(
      key: key,
      title: title,
      category: category,
      amount: amount,
      frequency: SubscriptionFrequency.monthly,
      nextDueDate: suggestedDueDate,
      anchorDay: anchorDay,
      anchorMonth: lastSeen.month,
      reminderEnabled: true,
      isConfirmed: true,
      source: SubscriptionSource.detected,
    );
  }
}
