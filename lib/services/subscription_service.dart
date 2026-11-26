import '../models/expense.dart';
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
        final withinTolerance = days.every((d) => (d - mid).abs() <= _dayTolerance);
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
      final mostCommonDay = _mostFrequent(group.map((e) => e.date.day).toList());

      result.add(SubscriptionInfo(
        key: entry.key,
        title: group.first.title,
        category: group.first.category,
        amount: avgAmount,
        dayOfMonth: mostCommonDay,
        isAutoDetected: true,
        isActive: true,
      ));
    }

    return result;
  }

  static List<SubscriptionInfo> loadFromHive(HiveService hiveService) {
    final data = hiveService.getAllSubscriptions();
    return data.values.map((m) => SubscriptionInfo.fromMap(m)).toList();
  }

  static Future<void> saveToHive(HiveService hiveService, List<SubscriptionInfo> subs) async {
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

  /// Cek jika title cocok dengan subscription yang sudah dikenal
  static bool isKnownSubscription(String title, List<SubscriptionInfo> subs) {
    final norm = normalizeTitle(title);
    final normWords = norm.split(' ').toSet();
    return subs.any((s) {
      final subNorm = normalizeTitle(s.title);
      final subWords = subNorm.split(' ').toSet();
      if (normWords.isNotEmpty &&
          (normWords.every((w) => subWords.contains(w)) ||
              subWords.every((w) => normWords.contains(w)))) {
        return true;
      }
      return similarity(norm, subNorm) >= _similarityThreshold;
    });
  }
}
