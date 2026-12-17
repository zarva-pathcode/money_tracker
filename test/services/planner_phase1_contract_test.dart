import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';

void main() {
  group('PlannerFollowUpQuestion parser', () {
    test('membaca field baru, membatasi options 5, allowOther, helperText, maxSelect clamp', () {
      final q = PlannerFollowUpQuestion.fromJson({
        'id': 'q1',
        'question': 'Pilih pos yang ingin diatur',
        'type': 'multiple_choice',
        'options': ['Makanan', 'Transportasi', 'Belanja', 'Hiburan', 'Kesehatan', 'Lainnya'],
        'allowOther': true,
        'helperText': 'Boleh pilih lebih dari satu',
        'maxSelect': 9,
      });
      expect(q.type, 'multiple_choice');
      expect(q.options, hasLength(5));
      expect(q.allowOther, isTrue);
      expect(q.helperText, 'Boleh pilih lebih dari satu');
      expect(q.maxSelect, 5);

      final lower = PlannerFollowUpQuestion.fromJson({
        'id': 'q2',
        'question': 'Q',
        'type': 'multiple_choice',
        'options': ['A', 'B'],
        'maxSelect': 1,
      });
      expect(lower.maxSelect, 2);
      expect(lower.allowOther, isFalse);
    });

    test('fallback field lama inputType/allowCustomText/helper dan degradasi <2 opsi', () {
      final old = PlannerFollowUpQuestion.fromJson({
        'id': 'q1',
        'question': 'Lama?',
        'inputType': 'single_choice',
        'options': ['Jarang', 'Sering'],
        'allowCustomText': true,
        'helper': 'Pilih yang mendekati',
      });
      expect(old.type, 'single_choice');
      expect(old.allowOther, isTrue);
      expect(old.allowFreeText, isTrue);
      expect(old.helperText, 'Pilih yang mendekati');
      expect(old.hint, 'Pilih yang mendekati');

      final degraded = PlannerFollowUpQuestion.fromJson({
        'id': 'q2',
        'question': 'Hanya satu opsi',
        'type': 'multiple_choice',
        'options': ['Satu'],
      });
      expect(degraded.type, 'text');
      expect(degraded.options, isEmpty);

      final unknown = PlannerFollowUpQuestion.fromJson({
        'id': 'q3',
        'question': 'Tipe asing',
        'type': 'dropdown',
        'options': ['A', 'B'],
      });
      expect(unknown.type, 'text');

      final missing = PlannerFollowUpQuestion.fromJson({
        'id': 'q4',
        'question': 'Tanpa tipe',
        'options': ['A', 'B'],
      });
      expect(missing.type, 'text');
      expect(missing.allowOther, isFalse);
    });

    test('degradasi options <2 pada text dan round-trip storage mempertahankan tipe', () {
      final q = PlannerFollowUpQuestion.fromJson({
        'id': 'q1',
        'question': 'Tulis jawaban',
        'type': 'text',
        'helperText': 'Singkat saja',
      });
      final restored = PlannerFollowUpQuestion.fromJson(q.toStorageMap());
      expect(restored.type, 'text');
      expect(restored.helperText, 'Singkat saja');
      expect(restored.maxSelect, 3);
    });
  });

  group('PlannerFollowUpAnswer & payload selectedOptions', () {
    test('selectedOptions + answer gabungan rapi dan teks Lainnya disanitasi', () {
      const answer = PlannerFollowUpAnswer(
        questionId: 'q1',
        question: 'Q',
        selectedOptions: ['Makanan', 'Transportasi'],
        freeText: '  jajan   sore  ',
      );
      expect(answer.combinedAnswer, 'Makanan · Transportasi · jajan sore');
      expect(answer.toApiJson()['answer'], 'Makanan · Transportasi · jajan sore');
      expect(answer.toApiJson()['selectedOptions'], ['Makanan', 'Transportasi']);
      expect(answer.sanitizedFreeText, 'jajan sore');
    });

    test('gateway mengirim selectedOptions dan answer, serta mem-parse explainable fields', () async {
      Map<String, dynamic>? sentBody;
      final client = MockClient((request) async {
        sentBody = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        return http.Response(
          jsonEncode({
            'options': [
              {
                'id': 'balanced',
                'title': 'Seimbang',
                'subtitle': 'Pas',
                'isRecommended': true,
                'variableWeight': 0.45,
                'lifestyleWeight': 0.25,
                'savingWeight': 0.30,
                'framework': {
                  'code': 'ADAPTIVE_50_30_20',
                  'name': 'Adaptive 50/30/20',
                  'basis': 'Prinsip dasar arus kas',
                  'whyItFits': 'Cocok dengan pemasukan tetap',
                },
                'tradeOff': 'Tabungan lebih lambat dibanding agresif.',
                'categoryRationales': {
                  'Makanan': 'Porsi makan tetap terjaga.',
                  'Transportasi': 'Biaya mobilitas rutin.',
                  'Belanja': 'Belanja kebutuhan.',
                  'Hiburan': 'Hiburan terukur.',
                  'Tagihan': 'Tagihan rutin.',
                  'Kesehatan': 'Proteksi kesehatan.',
                  'Lainnya': 'Dana fleksibel.',
                },
              },
            ],
          }),
          200,
        );
      });
      final service = GatewayPlannerService(
        baseUrl: 'https://example.workers.dev',
        appToken: 'app-tok',
        deviceIdProvider: () async => 'dev-1',
        client: client,
      );
      const input = FinancialPlanCoreInput(monthlyIncome: 6000000);
      final result = await service.generatePlan(
        input: input,
        diagnosis: FinancialPlannerEngine.calculateDiagnosis(input),
        answers: const [
          PlannerFollowUpAnswer(
            questionId: 'q1',
            question: 'Pos bocor?',
            selectedOptions: ['Makanan', 'Transportasi'],
            freeText: '  jajan   sore  ',
          ),
        ],
      );
      expect(result, isA<PlannerGenerateSuccess>());
      final success = result as PlannerGenerateSuccess;
      final draft = success.options.single;
      expect(sentBody!['followUpAnswers'], isA<List>());
      final sent = (sentBody!['followUpAnswers'] as List).single as Map;
      expect(sent['answer'], 'Makanan · Transportasi · jajan sore');
      expect(sent['selectedOptions'], ['Makanan', 'Transportasi']);

      expect(draft.framework?.name, 'Adaptive 50/30/20');
      expect(draft.tradeOff, 'Tabungan lebih lambat dibanding agresif.');
      expect(
        lookupPlannerCategoryRationale(draft.categoryRationales, '  makanan & minuman  '),
        'Porsi makan tetap terjaga.',
      );

      final hydrated = FinancialPlannerEngine.hydrateAiPlan(
        input,
        [draft],
      ).single;
      expect(hydrated.framework?.name, 'Adaptive 50/30/20');
      expect(hydrated.tradeOff, 'Tabungan lebih lambat dibanding agresif.');
      expect(
        hydrated.rationaleForCategory('TRANSPORTASI'),
        'Biaya mobilitas rutin.',
      );
      expect(hydrated.lockedCategories, isEmpty);
    });
  });

  group('Backward compatibility data Hive/JSON lama', () {
    test('profile lama tanpa framework/tradeOff/categoryRationales/lockedCategories tetap terbuka', () {
      const input = FinancialPlanCoreInput(monthlyIncome: 8000000);
      final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
      final option = FinancialPlannerEngine.generateStandardPlan(input).first;
      final oldOptionMap = option.toStorageMap()
        ..remove('framework')
        ..remove('tradeOff')
        ..remove('categoryRationales')
        ..remove('lockedCategories');
      final oldProfileMap = <String, dynamic>{
        'id': 'legacy-plan',
        'createdAt': '2026-01-01T00:00:00.000',
        'updatedAt': '2026-01-01T00:00:00.000',
        'input': input.toStorageMap(),
        'diagnosis': diagnosis.toStorageMap(),
        'options': [oldOptionMap],
        'selectedOptionId': option.id,
        'isAiPersonalized': false,
        'followUpAnswers': <dynamic>[],
      };

      final profile = FinancialPlanProfile.fromStorageMap(oldProfileMap);
      expect(profile.id, 'legacy-plan');
      expect(profile.options.single.framework, isNull);
      expect(profile.options.single.tradeOff, isEmpty);
      expect(profile.options.single.categoryRationales, isEmpty);
      expect(profile.options.single.lockedCategories, isEmpty);
      expect(profile.options.single.rationaleForCategory('Makanan'), isNull);
      expect(profile.lockedCategories, isEmpty);
      expect(profile.copyWith().toStorageMap()['id'], 'legacy-plan');
    });

    test('draft lama dengan pertanyaan opsi tanpa type tetap dibaca sebagai single choice', () {
      const input = FinancialPlanCoreInput(monthlyIncome: 6000000);
      final draftMap = <String, dynamic>{
        'currentStep': 3,
        'input': input.toStorageMap(),
        'questions': [
          {
            'id': 'q1',
            'question': 'Pilih pos',
            'options': ['Makanan', 'Belanja'],
            'allowFreeText': true,
          },
        ],
        'answers': <dynamic>[],
        'updatedAt': '2026-01-01T00:00:00.000',
      };
      final draft = FinancialPlanDraft.fromStorageMap(draftMap);
      expect(draft.questions.single.type, 'single_choice');
      expect(draft.questions.single.allowFreeText, isTrue);
    });
  });
}
