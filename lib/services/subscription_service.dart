import '../models/expense.dart';
import '../models/subscription.dart';
import '../services/text_normalizer.dart';
import '../services/hive_service.dart';

class SubscriptionInfo {
  final String key;
  String title;
  String category;
  double amount;
  int dayOfMonth;
  bool isAutoDetected;
  bool isActive;

  SubscriptionInfo({
    required this.key,
    required this.title,
    required this.category,
    required this.amount,
    required this.dayOfMonth,
    this.isAutoDetected = false,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() => {
    'key': key,
    'title': title,
    'category': category,
    'amount': amount,
    'dayOfMonth': dayOfMonth,
    'isAutoDetected': isAutoDetected,
    'isActive': isActive,
  };

  factory SubscriptionInfo.fromMap(Map<String, dynamic> m) {
    double toDouble(dynamic v, [double fallback = 0.0]) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    int toInt(dynamic v, [int fallback = 1]) {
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

    return SubscriptionInfo(
      key: m['key'].toString(),
      title: (m['title'] ?? '').toString(),
      category: (m['category'] ?? '').toString(),
      amount: toDouble(m['amount']),
      dayOfMonth: toInt(m['dayOfMonth'], 1),
      isAutoDetected: toBool(m['isAutoDetected'], false),
      isActive: toBool(m['isActive'], true),
    );
  }
}

class SubscriptionService {
  static const double _similarityThreshold = 0.8;
  static const int _minOccurrences = 3;
  static const int _dayTolerance = 2;

  static String normalizeKey(String title) => normalizeTitle(title);

  static DateTime addMonth(DateTime date, {required int anchorDay}) {
    final nextMonth = date.month + 1;
    final year = date.year + (nextMonth - 1) ~/ 12;
    final month = (nextMonth - 1) % 12 + 1;
    final day = anchorDay.clamp(1, DateTime(year, month + 1, 0).day);
    return DateTime(year, month, day);
  }

  static DateTime addYear(
    DateTime date, {
    required int anchorMonth,
    required int anchorDay,
  }) {
    final year = date.year + 1;
    final day = anchorDay.clamp(1, DateTime(year, anchorMonth + 1, 0).day);
    return DateTime(year, anchorMonth, day);
  }

  static DateTime nextOccurrence(Subscription sub) {
    return switch (sub.frequency) {
      SubscriptionFrequency.monthly => addMonth(
        sub.nextDueDate,
        anchorDay: sub.anchorDay,
      ),
      SubscriptionFrequency.yearly => addYear(
        sub.nextDueDate,
        anchorMonth: sub.anchorMonth,
        anchorDay: sub.anchorDay,
      ),
    };
  }

  /// Memajukan tagihan setelah pembayaran.
  ///
  /// Satu siklus selalu dilewati agar membayar lebih awal tidak
  /// mempertahankan tanggal yang sama.
  static Subscription advanceAfterPayment(Subscription sub, {DateTime? now}) {
    final current = now ?? DateTime.now();
    var next = nextOccurrence(sub);
    while (!next.isAfter(current)) {
      next = switch (sub.frequency) {
        SubscriptionFrequency.monthly => addMonth(
          next,
          anchorDay: sub.anchorDay,
        ),
        SubscriptionFrequency.yearly => addYear(
          next,
          anchorMonth: sub.anchorMonth,
          anchorDay: sub.anchorDay,
        ),
      };
    }
    return sub.copyWith(nextDueDate: next);
  }

  static List<SubscriptionCandidate> detectCandidates(
    List<Expense> allExpenses,
    List<Subscription> existing,
  ) {
    final exactBuckets = <String, List<Expense>>{};
    for (final expense in allExpenses) {
      if (expense.type != 'expense' ||
          expense.category == 'Tabungan' ||
          expense.amount <= 0) {
        continue;
      }
      final normalized = normalizeTitle(expense.title);
      if (normalized.isEmpty) continue;
      exactBuckets.putIfAbsent(normalized, () => <Expense>[]).add(expense);
    }

    final keys = exactBuckets.keys.toList();
    final processed = <String>{};
    final result = <SubscriptionCandidate>[];

    for (var i = 0; i < keys.length; i++) {
      final keyA = keys[i];
      if (processed.contains(keyA)) continue;
      processed.add(keyA);

      final group = List<Expense>.from(exactBuckets[keyA]!);
      for (var j = i + 1; j < keys.length; j++) {
        final keyB = keys[j];
        if (processed.contains(keyB)) continue;
        final maxLen = keyA.length > keyB.length ? keyA.length : keyB.length;
        final minLen = keyA.length < keyB.length ? keyA.length : keyB.length;
        if (maxLen > 0 && (minLen / maxLen) < 0.85) continue;
        if (similarity(keyA, keyB) >= 0.85) {
          group.addAll(exactBuckets[keyB]!);
          processed.add(keyB);
        }
      }

      if (group.length < _minOccurrences) continue;
      if (isKnownSubscription(keyA, existing)) continue;

      final months = group.map((e) => '${e.date.year}-${e.date.month}').toSet();
      if (months.length < 3) continue;

      final sorted = List<Expense>.from(group)
        ..sort((a, b) => a.date.compareTo(b.date));
      var intervalValid = true;
      for (var index = 1; index < sorted.length; index++) {
        final expected = addMonth(
          sorted[index - 1].date,
          anchorDay: sorted[index - 1].date.day,
        );
        if (sorted[index].date.difference(expected).inDays.abs() > 3) {
          intervalValid = false;
          break;
        }
      }
      if (!intervalValid) continue;

      final amounts = sorted.map((e) => e.amount).toList()..sort();
      final median = amounts[amounts.length ~/ 2];
      if (median <= 0) continue;
      var maxDeviation = 0.0;
      for (final amount in amounts) {
        final deviation = (amount - median).abs() / median;
        if (deviation > maxDeviation) maxDeviation = deviation;
      }
      if (maxDeviation > 0.35) continue;

      final anchorDay = _mostFrequent(sorted.map((e) => e.date.day).toList());
      final lastSeen = sorted.last.date;
      result.add(
        SubscriptionCandidate(
          key: keyA,
          title: sorted.first.title,
          category: sorted.first.category,
          amount: median,
          suggestedDueDate: addMonth(lastSeen, anchorDay: anchorDay),
          anchorDay: anchorDay,
          occurrences: sorted.length,
          lastSeen: lastSeen,
          hasAmountVariation: maxDeviation > 0.15,
        ),
      );
    }

    result.sort((a, b) => a.suggestedDueDate.compareTo(b.suggestedDueDate));
    return result;
  }

  static List<SubscriptionInfo> detectSubscriptions(List<Expense> allExpenses) {
    if (allExpenses.length < 5) return [];

    // Tahap 1 (O(n)): kelompokkan dulu berdasarkan judul ternormalisasi persis
    final exactBuckets = <String, List<Expense>>{};
    for (final e in allExpenses) {
      if (e.type != 'expense' || e.category == 'Tabungan') continue;
      final normalized = normalizeTitle(e.title);
      if (normalized.isEmpty) continue;
      exactBuckets.putIfAbsent(normalized, () => <Expense>[]).add(e);
    }

    // Tahap 2 (O(k^2) dengan length-ratio pruning): gabungkan kunci unik yang mirip
    final groups = <String, List<Expense>>{};
    final keys = exactBuckets.keys.toList();
    final processedKeys = <String>{};

    for (int i = 0; i < keys.length; i++) {
      final keyA = keys[i];
      if (processedKeys.contains(keyA)) continue;
      processedKeys.add(keyA);

      final group = List<Expense>.from(exactBuckets[keyA]!);
      for (int j = i + 1; j < keys.length; j++) {
        final keyB = keys[j];
        if (processedKeys.contains(keyB)) continue;

        final maxLen = keyA.length > keyB.length ? keyA.length : keyB.length;
        final minLen = keyA.length < keyB.length ? keyA.length : keyB.length;
        if (maxLen > 0 && (minLen / maxLen) < _similarityThreshold) continue;

        if (similarity(keyA, keyB) >= _similarityThreshold) {
          group.addAll(exactBuckets[keyB]!);
          processedKeys.add(keyB);
        }
      }

      if (group.length >= _minOccurrences) {
        // Cek apakah terjadi di tanggal yang mirip setiap bulan
        final days = group.map((e) => e.date.day).toList();
        final sortedDays = List<int>.from(days)..sort();
        final mid = sortedDays[sortedDays.length ~/ 2];
        final withinTolerance = days.every(
          (d) => (d - mid).abs() <= _dayTolerance,
        );
        if (withinTolerance) {
          groups[keyA] = group;
        }
      }
    }

    // Build SubscriptionInfo
    final result = <SubscriptionInfo>[];
    for (final entry in groups.entries) {
      final group = entry.value;
      final totalAmount = group.fold<double>(0, (s, e) => s + e.amount);
      final avgAmount = totalAmount / group.length;
      final mostCommonDay = _mostFrequent(
        group.map((e) => e.date.day).toList(),
      );

      result.add(
        SubscriptionInfo(
          key: entry.key,
          title: group.first.title,
          category: group.first.category,
          amount: avgAmount,
          dayOfMonth: mostCommonDay,
          isAutoDetected: true,
          isActive: true,
        ),
      );
    }

    return result;
  }

  static List<SubscriptionInfo> loadFromHive(HiveService hiveService) {
    final data = hiveService.getAllSubscriptions();
    return data.values.map((m) => SubscriptionInfo.fromMap(m)).toList();
  }

  static Future<void> saveToHive(
    HiveService hiveService,
    List<SubscriptionInfo> subs,
  ) async {
    for (final s in subs) {
      await hiveService.saveSubscription(s.key, s.toMap());
    }
  }

  static int _mostFrequent(List<int> items) {
    final freq = <int, int>{};
    int maxCount = 0;
    int mostFreq = items.first;
    for (final n in items) {
      final c = (freq[n] ?? 0) + 1;
      freq[n] = c;
      if (c > maxCount) {
        maxCount = c;
        mostFreq = n;
      }
    }
    return mostFreq;
  }

  /// Cek jika title cocok dengan subscription yang sudah dikenal.
  ///
  /// Menerima [Subscription] baru dan [SubscriptionInfo] lama selama masa
  /// migrasi; setelah data lama hilang, parameter dapat dipersempit.
  static bool isKnownSubscription(String title, List<Object> subs) {
    final norm = normalizeTitle(title);
    final normWords = norm.split(' ').toSet();
    for (final item in subs) {
      final String subTitle;
      if (item is Subscription) {
        subTitle = item.title;
      } else if (item is SubscriptionInfo) {
        subTitle = item.title;
      } else {
        continue;
      }
      final subNorm = normalizeTitle(subTitle);
      final subWords = subNorm.split(' ').toSet();
      if (normWords.isNotEmpty &&
          (normWords.every((w) => subWords.contains(w)) ||
              subWords.every((w) => normWords.contains(w)))) {
        return true;
      }
      if (similarity(norm, subNorm) >= _similarityThreshold) return true;
    }
    return false;
  }
}
