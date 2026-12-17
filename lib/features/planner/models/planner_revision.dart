import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/financial_plan.dart';

/// Satu putaran sanggahan yang dikirim kembali sebagai konteks revisi.
class PlannerRevisionTurn {
  const PlannerRevisionTurn({
    required this.feedback,
    required this.summary,
  });

  final String feedback;
  final String summary;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'feedback': feedback,
    'summary': summary,
  };

  factory PlannerRevisionTurn.fromJson(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    return PlannerRevisionTurn(
      feedback: (json['feedback'] ?? '').toString().trim(),
      summary: (json['summary'] ?? '').toString().trim(),
    );
  }
}

/// Penjelasan AI atas sanggahan dan perubahan yang dilakukan.
class PlannerRevisionExplanation {
  const PlannerRevisionExplanation({
    required this.acknowledgedFeedback,
    required this.changesMade,
    required this.tradeOffImpact,
    this.constraintNote,
  });

  final String acknowledgedFeedback;
  final List<String> changesMade;
  final String tradeOffImpact;
  final String? constraintNote;

  factory PlannerRevisionExplanation.fromJson(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final rawChanges = json['changesMade'];
    final changes =
        rawChanges is List
            ? rawChanges
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false)
            : const <String>[];
    final rawNote = json['constraintNote'];
    final note = rawNote?.toString().trim();
    return PlannerRevisionExplanation(
      acknowledgedFeedback:
          (json['acknowledgedFeedback'] ?? '').toString().trim(),
      changesMade: List<String>.unmodifiable(changes),
      tradeOffImpact: (json['tradeOffImpact'] ?? '').toString().trim(),
      constraintNote: (note == null || note.isEmpty) ? null : note,
    );
  }
}

/// Respons sukses `POST /v1/planner/revise`.
class PlannerRevisionResult {
  const PlannerRevisionResult({
    required this.revisedOption,
    required this.revisionExplanation,
    this.respectedLockedCategories = const <String>{},
    this.remainingQuota,
    this.meta,
  });

  final AiPlannerOptionDraft revisedOption;
  final PlannerRevisionExplanation revisionExplanation;
  final Set<String> respectedLockedCategories;
  final int? remainingQuota;
  final AiResponseMeta? meta;
}
