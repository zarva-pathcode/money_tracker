import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/utils/planner_text_sanitizer.dart';

import '../../planner/models/planner_revision.dart';

/// Status eksekusi kartu aksi di riwayat chat.
enum ChatActionStatus {
  pending,
  applied,
  rolledBack,
  superseded;

  static ChatActionStatus? fromWire(dynamic raw) {
    return switch (raw?.toString().trim()) {
      'pending' => ChatActionStatus.pending,
      'applied' => ChatActionStatus.applied,
      'rolled_back' || 'rolledBack' => ChatActionStatus.rolledBack,
      'superseded' => ChatActionStatus.superseded,
      _ => null,
    };
  }

  String get wireName => switch (this) {
    ChatActionStatus.pending => 'pending',
    ChatActionStatus.applied => 'applied',
    ChatActionStatus.rolledBack => 'rolled_back',
    ChatActionStatus.superseded => 'superseded',
  };

  String get label => switch (this) {
    ChatActionStatus.pending => 'Menunggu Persetujuan',
    ChatActionStatus.applied => 'Sudah Diterapkan',
    ChatActionStatus.rolledBack => 'Dibatalkan',
    ChatActionStatus.superseded => 'Digantikan Revisi Baru',
  };
}

/// Target tabungan khusus yang disarankan AI.
class ChatCustomGoal {
  const ChatCustomGoal({
    required this.name,
    required this.targetAmount,
    this.targetMonths,
  });

  final String name;
  final int targetAmount;
  final int? targetMonths;

  static ChatCustomGoal? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final rawName = json['name'];
    if (rawName is! String) return null;
    final name = PlannerTextSanitizer.customGoalName(rawName);
    if (name.isEmpty) return null;
    final rawAmount = json['targetAmount'];
    if (rawAmount is! num || !rawAmount.isFinite) return null;
    final amount = rawAmount.round();
    if (MoneyAmountValidator.validatePositive(amount.toDouble()) != null) {
      return null;
    }
    int? months;
    final rawMonths = json['targetMonths'];
    if (rawMonths is num && rawMonths.isFinite && rawMonths > 0) {
      months = rawMonths.round().clamp(1, 1200);
    }
    return ChatCustomGoal(
      name: name,
      targetAmount: amount,
      targetMonths: months,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'targetAmount': targetAmount,
    if (targetMonths != null) 'targetMonths': targetMonths,
  };
}

/// Saran tagihan/langganan rutin yang bisa dicentang pengguna.
class ChatRecurringSuggestion {
  const ChatRecurringSuggestion({
    required this.name,
    required this.amount,
    this.billingDay,
  });

  final String name;
  final int amount;
  final int? billingDay;

  static ChatRecurringSuggestion? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final rawName = json['name'];
    if (rawName is! String) return null;
    final name = PlannerTextSanitizer.sanitize(rawName, maxLength: 80);
    if (name.isEmpty) return null;
    final rawAmount = json['amount'];
    if (rawAmount is! num || !rawAmount.isFinite) return null;
    final amount = rawAmount.round();
    if (MoneyAmountValidator.validatePositive(amount.toDouble()) != null) {
      return null;
    }
    int? billingDay;
    final rawDay = json['billingDay'];
    if (rawDay is num && rawDay.isFinite) {
      billingDay = rawDay.round().clamp(1, 31);
    }
    return ChatRecurringSuggestion(
      name: name,
      amount: amount,
      billingDay: billingDay,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'amount': amount,
    if (billingDay != null) 'billingDay': billingDay,
  };
}

/// Profil keuangan yang disimpulkan AI untuk proposal rencana baru.
class ChatInferredProfile {
  const ChatInferredProfile({
    required this.monthlyIncome,
    required this.incomeType,
    required this.fixedObligations,
    this.customGoal,
    this.recurringSuggestions = const <ChatRecurringSuggestion>[],
  });

  final int monthlyIncome;
  final String incomeType;
  final int fixedObligations;
  final ChatCustomGoal? customGoal;
  final List<ChatRecurringSuggestion> recurringSuggestions;

  static ChatInferredProfile? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final rawIncome = json['monthlyIncome'];
    if (rawIncome is! num || !rawIncome.isFinite || rawIncome <= 0) {
      return null;
    }
    final monthlyIncome = rawIncome.round();
    if (MoneyAmountValidator.validatePositive(monthlyIncome.toDouble()) !=
        null) {
      return null;
    }
    final rawFixed = json['fixedObligations'];
    var fixed = 0;
    if (rawFixed is num && rawFixed.isFinite && rawFixed >= 0) {
      fixed = rawFixed.round().clamp(0, MoneyAmountValidator.maxAmount.toInt());
    }
    final rawList = json['recurringSuggestions'];
    final recurring = <ChatRecurringSuggestion>[];
    if (rawList is List) {
      for (final item in rawList) {
        final parsed = ChatRecurringSuggestion.fromJson(item);
        if (parsed != null) recurring.add(parsed);
        if (recurring.length >= 5) break;
      }
    }
    final rawIncomeType = json['incomeType'];
    final incomeType =
        rawIncomeType is String && rawIncomeType.trim().isNotEmpty
            ? rawIncomeType.trim().toLowerCase()
            : 'fixed';
    return ChatInferredProfile(
      monthlyIncome: monthlyIncome,
      incomeType: incomeType,
      fixedObligations: fixed,
      customGoal: ChatCustomGoal.fromJson(json['customGoal']),
      recurringSuggestions: List<ChatRecurringSuggestion>.unmodifiable(
        recurring,
      ),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'monthlyIncome': monthlyIncome,
    'incomeType': incomeType,
    'fixedObligations': fixedObligations,
    'customGoal': customGoal?.toJson(),
    'recurringSuggestions':
        recurringSuggestions.map((item) => item.toJson()).toList(),
  };
}

/// Aksi terstruktur dari `POST /v1/chat`.
sealed class ChatAction {
  const ChatAction();

  String get type;

  Map<String, dynamic> toJson();

  /// Fail-safe: tipe tidak dikenal atau payload rusak jatuh ke answer_only.
  static ChatAction fromJson(dynamic raw) {
    if (raw is! Map) return const ChatAnswerOnlyAction();
    try {
      final json = Map<String, dynamic>.from(raw);
      final type = (json['type'] ?? '').toString().trim().toLowerCase();
      switch (type) {
        case 'ask_user':
          final rawQuestions = json['questions'];
          if (rawQuestions is! List) {
            return const ChatAnswerOnlyAction();
          }
          final questions = <PlannerFollowUpQuestion>[];
          for (final item in rawQuestions) {
            if (item is! Map) continue;
            questions.add(
              PlannerFollowUpQuestion.fromJson(item, inferLegacyChoice: true),
            );
            if (questions.length >= 2) break;
          }
          if (questions.isEmpty) return const ChatAnswerOnlyAction();
          return ChatAskUserAction(
            questions: List<PlannerFollowUpQuestion>.unmodifiable(questions),
          );
        case 'propose_plan':
          final proposal = json['proposal'];
          if (proposal is! Map) return const ChatAnswerOnlyAction();
          final p = Map<String, dynamic>.from(proposal);
          final profile = ChatInferredProfile.fromJson(p['inferredProfile']);
          if (profile == null) return const ChatAnswerOnlyAction();
          final rawOption = p['planOption'];
          if (rawOption is! Map) return const ChatAnswerOnlyAction();
          final draft = AiPlannerOptionDraft.fromJson(rawOption);
          if (!_isValidDraft(draft)) return const ChatAnswerOnlyAction();
          final rawSummary = p['summary'];
          final summary =
              rawSummary is String && rawSummary.trim().isNotEmpty
                  ? PlannerTextSanitizer.sanitize(rawSummary, maxLength: 400)
                  : '';
          if (summary.isEmpty) return const ChatAnswerOnlyAction();
          final rawAssumptions = p['assumptions'];
          final assumptions =
              rawAssumptions is List
                  ? rawAssumptions
                      .map(
                        (e) => PlannerTextSanitizer.sanitize(
                          e.toString(),
                          maxLength: 240,
                        ),
                      )
                      .where((e) => e.isNotEmpty)
                      .take(3)
                      .toList(growable: false)
                  : const <String>[];
          return ChatProposePlanAction(
            summary: summary,
            inferredProfile: profile,
            planOption: draft,
            assumptions: List<String>.unmodifiable(assumptions),
          );
        case 'propose_revision':
          final proposal = json['proposal'];
          if (proposal is! Map) return const ChatAnswerOnlyAction();
          final p = Map<String, dynamic>.from(proposal);
          final rawSummary = p['summary'];
          final summary =
              rawSummary is String && rawSummary.trim().isNotEmpty
                  ? PlannerTextSanitizer.sanitize(rawSummary, maxLength: 400)
                  : '';
          if (summary.isEmpty) return const ChatAnswerOnlyAction();
          final rawOption = p['revisedOption'];
          if (rawOption is! Map) return const ChatAnswerOnlyAction();
          final draft = AiPlannerOptionDraft.fromJson(rawOption);
          if (!_isValidDraft(draft)) return const ChatAnswerOnlyAction();
          final rawExplanation = p['revisionExplanation'];
          if (rawExplanation is! Map) return const ChatAnswerOnlyAction();
          final explanation = PlannerRevisionExplanation.fromJson(
            Map<String, dynamic>.from(rawExplanation),
          );
          final rawRespected = p['respectedLockedCategories'];
          final respected =
              rawRespected is List
                  ? rawRespected
                      .map((e) => e.toString().trim())
                      .where((e) => e.isNotEmpty)
                      .toSet()
                  : const <String>{};
          final rawRecurring = p['recurringSuggestions'];
          final recurring = <ChatRecurringSuggestion>[];
          if (rawRecurring is List) {
            for (final item in rawRecurring) {
              final parsed = ChatRecurringSuggestion.fromJson(item);
              if (parsed != null) recurring.add(parsed);
              if (recurring.length >= 5) break;
            }
          }
          return ChatProposeRevisionAction(
            summary: summary,
            revisedOption: draft,
            revisionExplanation: explanation,
            respectedLockedCategories: Set<String>.unmodifiable(respected),
            customGoalUpdate: ChatCustomGoal.fromJson(p['customGoalUpdate']),
            recurringSuggestions: List<ChatRecurringSuggestion>.unmodifiable(
              recurring,
            ),
          );
        default:
          return const ChatAnswerOnlyAction();
      }
    } catch (_) {
      return const ChatAnswerOnlyAction();
    }
  }

  static bool _isValidDraft(AiPlannerOptionDraft draft) {
    if (draft.name.trim().isEmpty) return false;
    var weightsSum = 0.0;
    for (final value in draft.categoryWeights.values) {
      if (value.isFinite && value > 0) weightsSum += value;
    }
    if (weightsSum <= 0) return false;
    final main =
        draft.variableWeight + draft.lifestyleWeight + draft.savingWeight;
    return main.isFinite && main > 0;
  }
}

class ChatAnswerOnlyAction extends ChatAction {
  const ChatAnswerOnlyAction();

  @override
  String get type => 'answer_only';

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{'type': type};
}

class ChatAskUserAction extends ChatAction {
  const ChatAskUserAction({required this.questions});

  final List<PlannerFollowUpQuestion> questions;

  @override
  String get type => 'ask_user';

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type,
    'questions': questions.map((q) => q.toStorageMap()).toList(),
  };
}

class ChatProposePlanAction extends ChatAction {
  const ChatProposePlanAction({
    required this.summary,
    required this.inferredProfile,
    required this.planOption,
    this.assumptions = const <String>[],
  });

  final String summary;
  final ChatInferredProfile inferredProfile;
  final AiPlannerOptionDraft planOption;
  final List<String> assumptions;

  @override
  String get type => 'propose_plan';

  ChatProposePlanAction copyWith({AiPlannerOptionDraft? planOption}) {
    return ChatProposePlanAction(
      summary: summary,
      inferredProfile: inferredProfile,
      planOption: planOption ?? this.planOption,
      assumptions: assumptions,
    );
  }

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type,
    'status': 'requires_approval',
    'proposal': <String, dynamic>{
      'summary': summary,
      'inferredProfile': inferredProfile.toJson(),
      'planOption': _draftToJson(planOption),
      'assumptions': assumptions,
    },
  };
}

class ChatProposeRevisionAction extends ChatAction {
  const ChatProposeRevisionAction({
    required this.summary,
    required this.revisedOption,
    required this.revisionExplanation,
    this.respectedLockedCategories = const <String>{},
    this.customGoalUpdate,
    this.recurringSuggestions = const <ChatRecurringSuggestion>[],
  });

  final String summary;
  final AiPlannerOptionDraft revisedOption;
  final PlannerRevisionExplanation revisionExplanation;
  final Set<String> respectedLockedCategories;
  final ChatCustomGoal? customGoalUpdate;
  final List<ChatRecurringSuggestion> recurringSuggestions;

  @override
  String get type => 'propose_revision';

  ChatProposeRevisionAction copyWith({AiPlannerOptionDraft? revisedOption}) {
    return ChatProposeRevisionAction(
      summary: summary,
      revisedOption: revisedOption ?? this.revisedOption,
      revisionExplanation: revisionExplanation,
      respectedLockedCategories: respectedLockedCategories,
      customGoalUpdate: customGoalUpdate,
      recurringSuggestions: recurringSuggestions,
    );
  }

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type,
    'status': 'requires_approval',
    'proposal': <String, dynamic>{
      'summary': summary,
      'revisedOption': _draftToJson(revisedOption),
      'revisionExplanation': <String, dynamic>{
        'acknowledgedFeedback': revisionExplanation.acknowledgedFeedback,
        'changesMade': revisionExplanation.changesMade,
        'tradeOffImpact': revisionExplanation.tradeOffImpact,
        if (revisionExplanation.constraintNote != null)
          'constraintNote': revisionExplanation.constraintNote,
      },
      'respectedLockedCategories':
          respectedLockedCategories.toList(growable: false),
      if (customGoalUpdate != null)
        'customGoalUpdate': customGoalUpdate!.toJson(),
      if (recurringSuggestions.isNotEmpty)
        'recurringSuggestions':
            recurringSuggestions.map((item) => item.toJson()).toList(),
    },
  };
}

Map<String, dynamic> _draftToJson(AiPlannerOptionDraft draft) {
  return <String, dynamic>{
    'id': draft.id,
    'title': draft.name,
    'subtitle': draft.tagline,
    'isRecommended': draft.isRecommended,
    'rationale': draft.rationale,
    'framework': draft.framework?.toStorageMap(),
    'tradeOff': draft.tradeOff,
    'categoryRationales': draft.categoryRationales,
    'variableWeight': draft.variableWeight,
    'lifestyleWeight': draft.lifestyleWeight,
    'savingWeight': draft.savingWeight,
    'categoryWeights': draft.categoryWeights,
    'actionSteps': draft.actionSteps,
    'lockedCategories': draft.lockedCategories.toList(growable: false),
  };
}
