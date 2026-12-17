import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';
import 'package:money_tracker/utils/constants.dart';

void main() {
  const input = FinancialPlanCoreInput(
    monthlyIncome: 6000000,
    housingCost: 1500000,
  );
  final diag = FinancialPlannerEngine.calculateDiagnosis(input);

  group('GatewayPlannerService', () {
    test(
      'fetchFollowUp & generatePlan mengirim kontrak Worker (profile, followUpAnswers, categories, mode) dan memparse title/subtitle/helper',
      () async {
        final recordedPaths = <String>[];
        final recordedHeaders = <Map<String, String>>[];
        final recordedBodies = <Map<String, dynamic>>[];
        int? lastQuota;

        final client = MockClient((request) async {
          recordedPaths.add(request.url.path);
          recordedHeaders.add(request.headers);
          recordedBodies.add(
            Map<String, dynamic>.from(jsonDecode(request.body) as Map),
          );
          if (request.url.path.endsWith('/follow-up')) {
            return http.Response(
              jsonEncode({
                'remainingQuota': 14,
                'quotaLimit': 20,
                'questions': [
                  {
                    'id': 'q1',
                    'question': 'Seberapa sering makan di luar?',
                    'helper': 'Pilih yang paling mendekati',
                    'inputType': 'single_choice',
                    'options': ['Jarang', 'Sering'],
                    'allowCustomText': true,
                  },
                  {
                    'id': 'q2',
                    'question': 'Apa kendala utama menabung?',
                    'helper': '',
                    'inputType': 'text',
                    'options': <String>[],
                    'allowCustomText': false,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'remainingQuota': 13,
              'meta': {'modeUsed': 'fast', 'isByok': true},
              'options': [
                {
                  'id': 'balanced',
                  'title': 'Seimbang AI',
                  'subtitle': 'Pas untukmu',
                  'isRecommended': true,
                  'variableWeight': 0.5,
                  'lifestyleWeight': 0.2,
                  'savingWeight': 0.3,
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
          getByokConfig:
              () => const ByokConfig(
                provider: ByokProviderType.gemini,
                apiKey: 'AIzaTest123',
              ),
          onQuotaSnapshot: (q, _) => lastQuota = q,
        );

        final followUp = await service.fetchFollowUp(
          input: input,
          diagnosis: diag,
        );
        expect(followUp, isA<PlannerFollowUpSuccess>());
        final okFollow = followUp as PlannerFollowUpSuccess;
        expect(okFollow.questions, hasLength(2));
        expect(okFollow.questions.first.hint, 'Pilih yang paling mendekati');
        expect(okFollow.questions.last.allowFreeText, isTrue);
        expect(okFollow.questions.last.hint, isNull);
        expect(lastQuota, 14);
        expect(recordedHeaders.first['X-User-Provider'], 'gemini');
        expect(recordedHeaders.first['X-User-Api-Key'], 'AIzaTest123');
        expect(recordedBodies.first['profile'], isA<Map>());
        expect(recordedBodies.first['mode'], 'fast');

        final generated = await service.generatePlan(
          input: input,
          diagnosis: diag,
          answers: const [
            PlannerFollowUpAnswer(
              questionId: 'q1',
              question: 'Seberapa sering makan di luar?',
              selectedOption: 'Jarang',
              freeText: 'Masak sendiri',
            ),
            // Chaos: jawaban kosong harus disaring agar Worker tidak 400.
            PlannerFollowUpAnswer(
              questionId: 'q2',
              question: 'Apa kendala utama menabung?',
              selectedOption: null,
              freeText: '   ',
            ),
          ],
        );
        expect(generated, isA<PlannerGenerateSuccess>());
        final okGen = generated as PlannerGenerateSuccess;
        expect(okGen.options.single.name, 'Seimbang AI');
        expect(okGen.options.single.tagline, 'Pas untukmu');
        expect(lastQuota, 13);
        expect(recordedPaths, ['/v1/planner/follow-up', '/v1/planner/generate']);

        final genBody = recordedBodies.last;
        expect(genBody['profile'], isA<Map>());
        expect(genBody['categories'], Constants.manualExpenseCategories);
        expect(genBody['mode'], 'fast');
        final sentAnswers = genBody['followUpAnswers'] as List;
        expect(sentAnswers, hasLength(1));
        expect(sentAnswers.single['id'], 'q1');
        expect(sentAnswers.single['answer'], 'Jarang · Masak sendiri');
      },
    );

    test(
      'HTTP 429 RATE_LIMITED menandai isQuotaExhausted dan mencatat kuota 0',
      () async {
        int? lastQuota;
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode({'code': 'RATE_LIMITED', 'message': 'Kuota habis'}),
            429,
          ),
        );
        final service = GatewayPlannerService(
          baseUrl: 'https://example.workers.dev',
          appToken: 'app-tok',
          deviceIdProvider: () async => 'dev-1',
          client: client,
          onQuotaSnapshot: (q, _) => lastQuota = q,
        );

        final res = await service.fetchFollowUp(input: input, diagnosis: diag);
        expect(res, isA<PlannerFollowUpFailure>());
        final fail = res as PlannerFollowUpFailure;
        expect(fail.isQuotaExhausted, isTrue);
        expect(lastQuota, 0);
      },
    );

    test('menyantiasi customGoalName dan personalNotes sebelum dikirim', () async {
      Map<String, dynamic>? sentBody;
      final client = MockClient((request) async {
        sentBody = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        return http.Response(
          jsonEncode({
            'questions': [
              {'id': 'q1', 'question': 'Pertanyaan?'},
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
      final dirty = FinancialPlanCoreInput(
        monthlyIncome: 6000000,
        customGoalName: '  Dana   Darurat  ',
        personalNotes: '  catatan   penting\n\n${List<String>.filled(700, 'x').join()}',
      );

      await service.fetchFollowUp(
        input: dirty,
        diagnosis: FinancialPlannerEngine.calculateDiagnosis(dirty),
      );

      final profile = sentBody!['profile'] as Map<String, dynamic>;
      expect(profile['customGoalName'], 'Dana Darurat');
      final notes = profile['personalNotes'] as String;
      expect(notes, startsWith('catatan penting x'));
      expect(notes, isNot(contains('  ')));
      expect(notes.length, lessThanOrEqualTo(500));
    });
  });
}
