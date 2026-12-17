import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/models/agentic_execution_receipt.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/ai_chat_session.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/services/agentic_plan_executor.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_ai_service.dart';

import '../helpers/fake_ai_service.dart';

Map<String, dynamic> _planOptionJson({Map<String, double>? categoryWeights}) {
  return <String, dynamic>{
    'id': 'balanced',
    'title': 'Rencana Seimbang',
    'subtitle': 'Jaga arus kas dan tabungan',
    'isRecommended': true,
    'rationale': 'Pilihan seimbang untuk pemasukan tetap.',
    'framework': <String, dynamic>{
      'code': 'ADAPTIVE_50_30_20',
      'name': 'Adaptasi Aturan 50/30/20',
      'basis': 'Kebutuhan / Keinginan / Tabungan.',
      'whyItFits': 'Cocok untuk arus kas positif.',
    },
    'tradeOff': 'Target tabungan lebih lambat dibanding opsi agresif.',
    'categoryRationales': <String, String>{
      'Makanan': 'Porsi makan dominan untuk kebutuhan pokok.',
      'Transportasi': 'Biaya mobilitas rutin.',
      'Lainnya': 'Penyerap kebutuhan tak terduga.',
    },
    'variableWeight': 0.45,
    'lifestyleWeight': 0.15,
    'savingWeight': 0.40,
    'categoryWeights':
        categoryWeights ??
        <String, double>{
          'Makanan': 0.50,
          'Transportasi': 0.25,
          'Lainnya': 0.25,
        },
    'actionSteps': <String>[
      'Tetapkan anggaran mingguan.',
      'Tinjau pengeluaran tiap Minggu.',
    ],
  };
}

Map<String, dynamic> _proposePlanJson({
  Map<String, double>? categoryWeights,
}) {
  return <String, dynamic>{
    'type': 'propose_plan',
    'status': 'requires_approval',
    'proposal': <String, dynamic>{
      'summary': 'Rencana menabung laptop 10 juta.',
      'inferredProfile': <String, dynamic>{
        'monthlyIncome': 5000000,
        'incomeType': 'fixed',
        'fixedObligations': 1600000,
        'customGoal': <String, dynamic>{
          'name': 'Laptop',
          'targetAmount': 10000000,
          'targetMonths': 24,
        },
        'recurringSuggestions': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Kos',
            'amount': 1000000,
            'billingDay': 1,
          },
          <String, dynamic>{
            'name': 'Cicilan motor',
            'amount': 600000,
            'billingDay': 5,
          },
        ],
      },
      'planOption': _planOptionJson(categoryWeights: categoryWeights),
      'assumptions': <String>['Pengeluaran makan diasumsikan wajar.'],
    },
  };
}

Map<String, dynamic> _proposeRevisionJson() {
  return <String, dynamic>{
    'type': 'propose_revision',
    'status': 'requires_approval',
    'proposal': <String, dynamic>{
      'summary': 'Mengurangi hiburan untuk menambah makan.',
      'revisedOption': <String, dynamic>{
        ..._planOptionJson(
          categoryWeights: const <String, double>{
            'Makanan': 0.50,
            'Hiburan': 0.10,
            'Tagihan': 0.25,
            'Lainnya': 0.15,
          },
        ),
        'title': 'Rencana Seimbang Revisi',
      },
      'revisionExplanation': <String, dynamic>{
        'acknowledgedFeedback': 'Sanggahan hiburan dipahami.',
        'changesMade': <String>['Hiburan diturunkan.', 'Makanan dinaikkan.'],
        'tradeOffImpact': 'Ruang hiburan lebih sempit.',
        'constraintNote': 'Tagihan tetap dijaga.',
      },
      'respectedLockedCategories': <String>['Tagihan'],
      'customGoalUpdate': <String, dynamic>{
        'name': 'Laptop',
        'targetAmount': 12000000,
        'targetMonths': 18,
      },
      'recurringSuggestions': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Spotify',
          'amount': 54990,
          'billingDay': 20,
        },
      ],
    },
  };
}

Map<String, dynamic> _askUserJson() {
  return <String, dynamic>{
    'type': 'ask_user',
    'questions': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'q1',
        'question': 'Berapa pemasukan bulananmu?',
        'type': 'single_choice',
        'options': <String>['Di bawah Rp 3 juta', 'Rp 5-10 juta'],
        'allowOther': true,
        'helperText': 'Pilih kisaran terdekat.',
      },
      <String, dynamic>{
        'id': 'q2',
        'question': 'Ceritakan kondisi lain',
        'inputType': 'single_choice',
        'options': <String>['Hanya satu opsi'],
        'allowCustomText': true,
        'helper': 'Opsional.',
      },
    ],
  };
}

const _baseInput = FinancialPlanCoreInput(
  monthlyIncome: 8000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 12000000,
  customGoalMonths: 12,
);

FinancialPlanProfile _profile() {
  final option = FinancialPlannerEngine.generateStandardPlan(_baseInput)
      .first
      .copyWith(lockedCategories: const <String>{'Tagihan'});
  return FinancialPlanProfile(
    id: 'plan-active',
    createdAt: DateTime(2026, 12, 17, 9),
    updatedAt: DateTime(2026, 12, 17, 9),
    input: _baseInput,
    diagnosis: FinancialPlannerEngine.calculateDiagnosis(_baseInput),
    options: <FinancialPlanOption>[option],
    selectedOptionId: option.id,
    isAiPersonalized: true,
    lockedCategories: const <String>{'Tagihan'},
  );
}

void main() {
  group('Kontrak action /v1/chat', () {
    test('propose_plan live payload diparse lengkap dan dihidrasi deterministik tanpa double-count fixed', () {
      final response = AiChatSuccess.fromJson(<String, dynamic>{
        'reply': 'Tinjau pratinjau lalu tekan Setujui & Jalankan.',
        'action': _proposePlanJson(),
        'remainingQuota': 14,
      });

      expect(response.action, isA<ChatProposePlanAction>());
      final action = response.action as ChatProposePlanAction;
      expect(action.summary, 'Rencana menabung laptop 10 juta.');
      expect(action.inferredProfile.monthlyIncome, 5000000);
      expect(action.inferredProfile.fixedObligations, 1600000);
      expect(action.inferredProfile.customGoal?.name, 'Laptop');
      expect(action.inferredProfile.customGoal?.targetAmount, 10000000);
      expect(action.inferredProfile.recurringSuggestions, hasLength(2));
      expect(action.planOption.id, 'balanced');
      expect(action.planOption.framework?.code, 'ADAPTIVE_50_30_20');
      expect(action.assumptions, ['Pengeluaran makan diasumsikan wajar.']);

      final hydration = AgenticPlanExecutor.hydrateProposal(action);
      final option = hydration.option;
      expect(hydration.input.monthlyIncome, 5000000);
      expect(hydration.input.totalFixed(), 1600000);
      expect(hydration.diagnosis.totalFixedObligations, 1600000);
      expect(hydration.diagnosis.disposableIncome, 3400000);
      expect(option.fixedAmount, 1600000);
      expect(option.savingAmount, 1360000);
      expect(option.categoryBudgets['Makanan'], 1020000);
      expect(option.categoryBudgets['Transportasi'], 510000);
      expect(option.categoryBudgets['Lainnya'], 510000);
      final categorySum = option.categoryBudgets.values.fold<int>(
        0,
        (sum, value) => sum + value,
      );
      expect(categorySum, option.variableAmount + option.lifestyleAmount);
      expect(categorySum, 2040000);
      expect(
        option.fixedAmount + categorySum + option.savingAmount,
        5000000,
      );
      expect(option.dailyAllowance, 68000);
      expect(option.customGoalEtaMonths, 8);
    });

    test('categoryWeights Tagihan 0.32 tidak memotong/menambah fixedObligations dua kali', () {
      final response = AiChatSuccess.fromJson(<String, dynamic>{
        'reply': 'Baik.',
        'action': _proposePlanJson(
          categoryWeights: const <String, double>{
            'Makanan': 0.34,
            'Transportasi': 0.17,
            'Tagihan': 0.32,
            'Lainnya': 0.17,
          },
        ),
      });
      final action = response.action as ChatProposePlanAction;
      final hydration = AgenticPlanExecutor.hydrateProposal(action);
      final option = hydration.option;
      final categorySum = option.categoryBudgets.values.fold<int>(
        0,
        (sum, value) => sum + value,
      );
      expect(option.fixedAmount, 1600000);
      expect(categorySum, 2040000);
      expect(option.categoryBudgets['Tagihan'], 652800);
      expect(
        option.fixedAmount + categorySum + option.savingAmount,
        5000000,
      );
      expect(option.dailyAllowance, 68000);
      expect(option.categoryBudgets.values.every((v) => v >= 0), isTrue);
    });

    test('ask_user memakai parser Fase 1 dan degradasi options<2 ke text', () {
      final response = AiChatSuccess.fromJson(<String, dynamic>{
        'reply': 'Butuh data pemasukan.',
        'action': _askUserJson(),
      });
      final action = response.action as ChatAskUserAction;
      expect(action.questions, hasLength(2));
      expect(action.questions.first.type, 'single_choice');
      expect(action.questions.first.allowOther, isTrue);
      expect(action.questions.first.helperText, 'Pilih kisaran terdekat.');
      expect(action.questions.last.type, 'text');
      expect(action.questions.last.options, isEmpty);
      expect(action.questions.last.allowOther, isTrue);
      expect(action.questions.last.helperText, 'Opsional.');
    });

    test('propose_revision memparse revisedOption, explanation, lock, goal, recurring', () {
      final response = AiChatSuccess.fromJson(<String, dynamic>{
        'reply': 'Tinjau revisinya.',
        'action': _proposeRevisionJson(),
      });
      final action = response.action as ChatProposeRevisionAction;
      expect(action.summary, 'Mengurangi hiburan untuk menambah makan.');
      expect(action.revisedOption.name, 'Rencana Seimbang Revisi');
      expect(action.revisedOption.categoryWeights['Tagihan'], 0.25);
      expect(action.respectedLockedCategories, {'Tagihan'});
      expect(
        action.revisionExplanation.acknowledgedFeedback,
        'Sanggahan hiburan dipahami.',
      );
      expect(action.revisionExplanation.constraintNote, 'Tagihan tetap dijaga.');
      expect(action.customGoalUpdate?.targetAmount, 12000000);
      expect(action.customGoalUpdate?.targetMonths, 18);
      expect(action.recurringSuggestions.single.name, 'Spotify');
    });

    test('answer_only dan fail-safe data lama/rusak/tidak dikenal', () {
      expect(
        AiChatSuccess.fromJson(<String, dynamic>{
          'reply': 'Halo',
          'action': <String, dynamic>{'type': 'answer_only'},
        }).action,
        isA<ChatAnswerOnlyAction>(),
      );
      for (final bad in <dynamic>[
        null,
        'bukan-map',
        <String, dynamic>{'type': 'tidak_dikenal'},
        <String, dynamic>{'type': 'propose_plan'},
        <String, dynamic>{
          'type': 'propose_plan',
          'proposal': <String, dynamic>{
            'summary': 'x',
            'inferredProfile': <String, dynamic>{'monthlyIncome': 0},
            'planOption': _planOptionJson(),
          },
        },
        <String, dynamic>{'type': 'ask_user', 'questions': <dynamic>[]},
      ]) {
        final parsed = ChatAction.fromJson(bad);
        expect(parsed, isA<ChatAnswerOnlyAction>(), reason: '$bad');
      }
    });

    test('GatewayAiService mengirim financialContext.activePlan lengkap', () async {
      Map<String, dynamic>? sentBody;
      final client = MockClient((request) async {
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'reply': 'Siap.',
            'action': <String, dynamic>{'type': 'answer_only'},
          }),
          200,
        );
      });
      final service = GatewayAiService(
        baseUrl: 'https://worker.example.com',
        appToken: 'app-token',
        deviceIdProvider: () async => 'device-1',
        client: client,
      );
      final summary = _profile().toAiContextSummary();

      await service.send(
        AiChatRequest(
          message: 'Kurangi hiburan dong',
          financialContext: <String, dynamic>{
            'availableCash': 500000,
            'activePlan': summary,
          },
        ),
      );

      final context = sentBody!['financialContext'] as Map<String, dynamic>;
      final active = context['activePlan'] as Map<String, dynamic>;
      expect(active['id'], isIn(<String>['protective', 'balanced', 'accelerated']));
      expect(active['title'], isNotEmpty);
      expect(active['monthlyIncome'], 8000000);
      final weights = active['categoryWeights'] as Map<String, dynamic>;
      expect(weights, isNotEmpty);
      expect(weights.containsKey('Tagihan'), isTrue);
      final total = weights.values
          .map((e) => (e as num).toDouble())
          .fold<double>(0, (sum, value) => sum + value);
      expect(total, closeTo(1.0, 1e-9));
      expect(active['variableWeight'], isA<num>());
      expect(active['lifestyleWeight'], isA<num>());
      expect(active['savingWeight'], isA<num>());
      expect(active['lockedCategories'], contains('Tagihan'));
    });

    test('serialisasi Hive pesan lama tanpa action dan pesan baru dengan receipt', () {
      const legacy = AiChatMessage(
        role: 'model',
        text: 'Jawaban lama tanpa action.',
      );
      final legacyMap = legacy.toStorageMap();
      expect(legacyMap.containsKey('action'), isFalse);
      final legacyRestored = AiChatMessage.fromStorageMap(legacyMap);
      expect(legacyRestored.action, isNull);
      expect(legacyRestored.actionStatus, isNull);
      expect(legacyRestored.answeredQuestions, isFalse);

      final receipt = AgenticExecutionReceipt(
        appliedAt: DateTime(2026, 12, 17, 10),
        dailyAllowance: 68000,
        summaryLines: const <String>['Rencana diterapkan.'],
        previousBudgets: const <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'b1',
            'category': 'Makanan',
            'limitAmount': 500000.0,
            'threshold': 80.0,
            'granularity': 'monthly',
          },
        ],
        createdRecurringIds: const <String>['agent_kos_1'],
        createdGoalId: 'goal-1',
      );
      final message = AiChatMessage(
        role: 'model',
        text: 'Tinjau proposal.',
        action: ChatAction.fromJson(_proposePlanJson()),
        actionStatus: ChatActionStatus.applied,
        answeredQuestions: true,
        executionReceipt: receipt,
      );
      final session = AiChatSession(
        id: 'sess-1',
        title: 'Rencana Laptop',
        createdAt: DateTime(2026, 12, 17, 9),
        updatedAt: DateTime(2026, 12, 17, 10),
        messages: <AiChatMessage>[
          const AiChatMessage(role: 'user', text: 'Buat rencana'),
          message,
        ],
      );
      final restoredSession = AiChatSession.fromStorageMap(
        session.toStorageMap(),
      );
      final restored = restoredSession.messages.last;
      expect(restored.action, isA<ChatProposePlanAction>());
      expect(restored.actionStatus, ChatActionStatus.applied);
      expect(restored.answeredQuestions, isTrue);
      expect(restored.executionReceipt?.dailyAllowance, 68000);
      expect(
        restored.executionReceipt?.previousBudgetItems.single.category,
        'Makanan',
      );
      expect(
        restored.executionReceipt?.createdRecurringIds,
        <String>['agent_kos_1'],
      );
    });

    test('proposal baru otomatis men-supersede proposal pending lama', () async {
      final fake = FakeAiService();
      final provider = AiChatProvider(aiService: fake);
      addTearDown(provider.dispose);

      final first = provider.ask('Buat rencana A');
      fake.completeLast(
        AiChatSuccess(
          reply: 'Proposal A.',
          action: ChatAction.fromJson(_proposePlanJson()),
        ),
      );
      await first;
      expect(provider.history.last.actionStatus, ChatActionStatus.pending);

      final second = provider.ask('Buat rencana B');
      fake.completeLast(
        AiChatSuccess(
          reply: 'Proposal B.',
          action: ChatAction.fromJson(_proposePlanJson()),
        ),
      );
      await second;

      final modelMessages =
          provider.history.where((m) => m.role == 'model').toList();
      expect(modelMessages, hasLength(2));
      expect(modelMessages.first.actionStatus, ChatActionStatus.superseded);
      expect(modelMessages.last.actionStatus, ChatActionStatus.pending);
    });
  });
}

extension on FinancialPlanCoreInput {
  int totalFixed() =>
      housingCost + familySupportCost + otherFixedCost +
      (hasActiveDebt ? monthlyDebtPayment : 0);
}
