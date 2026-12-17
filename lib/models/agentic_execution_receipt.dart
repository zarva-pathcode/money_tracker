import 'budget_item.dart';
import 'financial_plan.dart';
import 'plan_item.dart';

/// Bukti eksekusi proposal AI beserta snapshot lokal untuk rollback.
///
/// Seluruh snapshot disimpan sebagai Map JSON agar ikut tersimpan di Hive
/// bersama riwayat chat dan tetap terbaca setelah aplikasi dibuka ulang.
class AgenticExecutionReceipt {
  const AgenticExecutionReceipt({
    required this.appliedAt,
    required this.dailyAllowance,
    required this.summaryLines,
    this.previousActivePlan,
    this.previousBudgets = const <Map<String, dynamic>>[],
    this.previousGoalState,
    this.createdGoalId,
    this.createdGoalTitle,
    this.createdRecurringIds = const <String>[],
    this.duplicateRecurringTitles = const <String>[],
    this.rollbackNotes = const <String>[],
  });

  final DateTime appliedAt;
  final int dailyAllowance;
  final List<String> summaryLines;

  /// `FinancialPlanProfile.toStorageMap()` sebelum eksekusi, null bila belum ada.
  final Map<String, dynamic>? previousActivePlan;

  /// `BudgetItem.toMap()` sebelum eksekusi.
  final List<Map<String, dynamic>> previousBudgets;

  /// `PlanItem.toMap()` sebelum target diperbarui.
  final Map<String, dynamic>? previousGoalState;

  /// ID target yang dibuat baru (untuk dihapus saat rollback bila saldonya 0).
  final String? createdGoalId;
  final String? createdGoalTitle;

  /// ID langganan/tagihan rutin yang dibuat baru (dihapus saat rollback).
  final List<String> createdRecurringIds;
  final List<String> duplicateRecurringTitles;
  final List<String> rollbackNotes;

  bool get hasRollbackNotes => rollbackNotes.isNotEmpty;

  AgenticExecutionReceipt copyWith({
    List<String>? rollbackNotes,
    List<String>? summaryLines,
  }) {
    return AgenticExecutionReceipt(
      appliedAt: appliedAt,
      dailyAllowance: dailyAllowance,
      summaryLines: summaryLines ?? this.summaryLines,
      previousActivePlan: previousActivePlan,
      previousBudgets: previousBudgets,
      previousGoalState: previousGoalState,
      createdGoalId: createdGoalId,
      createdGoalTitle: createdGoalTitle,
      createdRecurringIds: createdRecurringIds,
      duplicateRecurringTitles: duplicateRecurringTitles,
      rollbackNotes: rollbackNotes ?? this.rollbackNotes,
    );
  }

  FinancialPlanProfile? get previousProfile {
    final raw = previousActivePlan;
    if (raw == null) return null;
    try {
      return FinancialPlanProfile.fromStorageMap(raw);
    } catch (_) {
      return null;
    }
  }

  List<BudgetItem> get previousBudgetItems {
    final result = <BudgetItem>[];
    for (final raw in previousBudgets) {
      try {
        result.add(BudgetItem.fromMap(raw));
      } catch (_) {
        // Snapshot korup dilewati agar rollback tetap berjalan untuk data lain.
      }
    }
    return result;
  }

  PlanItem? get previousGoal {
    final raw = previousGoalState;
    if (raw == null) return null;
    try {
      return PlanItem.fromMap(raw);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'appliedAt': appliedAt.toIso8601String(),
    'dailyAllowance': dailyAllowance,
    'summaryLines': summaryLines,
    if (previousActivePlan != null)
      'previousActivePlan': previousActivePlan,
    'previousBudgets': previousBudgets,
    if (previousGoalState != null) 'previousGoalState': previousGoalState,
    if (createdGoalId != null) 'createdGoalId': createdGoalId,
    if (createdGoalTitle != null) 'createdGoalTitle': createdGoalTitle,
    if (createdRecurringIds.isNotEmpty)
      'createdRecurringIds': createdRecurringIds,
    if (duplicateRecurringTitles.isNotEmpty)
      'duplicateRecurringTitles': duplicateRecurringTitles,
    if (rollbackNotes.isNotEmpty) 'rollbackNotes': rollbackNotes,
  };

  static AgenticExecutionReceipt? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    try {
      final json = Map<String, dynamic>.from(raw);
      final appliedAt =
          DateTime.tryParse((json['appliedAt'] ?? '').toString()) ??
          DateTime.now();
      final rawSummary = json['summaryLines'];
      final summary =
          rawSummary is List
              ? rawSummary.map((e) => e.toString()).toList(growable: false)
              : const <String>[];
      final rawBudgets = json['previousBudgets'];
      final budgets =
          rawBudgets is List
              ? rawBudgets
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList(growable: false)
              : const <Map<String, dynamic>>[];
      final rawRecurring = json['createdRecurringIds'];
      final recurring =
          rawRecurring is List
              ? rawRecurring.map((e) => e.toString()).toList(growable: false)
              : const <String>[];
      final rawDuplicates = json['duplicateRecurringTitles'];
      final duplicates =
          rawDuplicates is List
              ? rawDuplicates.map((e) => e.toString()).toList(growable: false)
              : const <String>[];
      final rawNotes = json['rollbackNotes'];
      final notes =
          rawNotes is List
              ? rawNotes.map((e) => e.toString()).toList(growable: false)
              : const <String>[];
      final rawPreviousPlan = json['previousActivePlan'];
      final rawPreviousGoal = json['previousGoalState'];
      final daily = json['dailyAllowance'];
      return AgenticExecutionReceipt(
        appliedAt: appliedAt,
        dailyAllowance: daily is num && daily.isFinite ? daily.round() : 0,
        summaryLines: List<String>.unmodifiable(summary),
        previousActivePlan:
            rawPreviousPlan is Map
                ? Map<String, dynamic>.from(rawPreviousPlan)
                : null,
        previousBudgets: List<Map<String, dynamic>>.unmodifiable(budgets),
        previousGoalState:
            rawPreviousGoal is Map
                ? Map<String, dynamic>.from(rawPreviousGoal)
                : null,
        createdGoalId: json['createdGoalId']?.toString(),
        createdGoalTitle: json['createdGoalTitle']?.toString(),
        createdRecurringIds: List<String>.unmodifiable(recurring),
        duplicateRecurringTitles: List<String>.unmodifiable(duplicates),
        rollbackNotes: List<String>.unmodifiable(notes),
      );
    } catch (_) {
      return null;
    }
  }
}
