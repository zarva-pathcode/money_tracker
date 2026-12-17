import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:money_tracker/features/planner/models/planner_revision.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/gateway_planner_service.dart';

const _input = FinancialPlanCoreInput(
  monthlyIncome: 10000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 12000000,
  customGoalMonths: 12,
);

FinancialDiagnosis _diag() =>
    FinancialPlannerEngine.calculateDiagnosis(_input);

FinancialPlanOption _currentOption() => FinancialPlannerEngine.generateStandardPlan(
  _input,
).first.copyWith(lockedCategories: const <String>{'Tagihan'});

Map<String, dynamic> _successBody({bool byok = false}) => <String, dynamic>{
  'remainingQuota': byok ? null : 9,
  'meta': <String, dynamic>{
    'modeUsed': 'thinking',
    'providerUsed': byok ? 'openrouter' : 'gemini',
    'isFallback': false,
    'isByok': byok,
  },
  'respectedLockedCategories': <String>['Tagihan'],
  'revisedOption': <String, dynamic>{
    'id': 'balanced',
    'title': 'Seimbang Revisi',
    'subtitle': 'Lebih longgar untuk makan',
    'isRecommended': true,
    'rationale': 'Menyesuaikan porsi makan harian.',
    'framework': <String, dynamic>{
      'code': 'ADAPTIVE_50_30_20',
      'name': 'Adaptive 50/30/20',
      'basis': 'Prinsip pembagian arus kas.',
      'whyItFits': 'Cocok dengan sanggahan makan mepet.',
    },
    'tradeOff': 'Tabungan sedikit lebih lambat.',
    'categoryRationales': <String, String>{
      'Makanan': 'Porsi makan dinaikkan.',
    },
    'variableWeight': 0.50,
    'lifestyleWeight': 0.15,
    'savingWeight': 0.35,
    'categoryWeights': <String, double>{
      'Makanan': 0.45,
      'Transportasi': 0.15,
      'Belanja': 0.12,
      'Hiburan': 0.08,
      'Tagihan': 0.08,
      'Kesehatan': 0.05,
      'Lainnya': 0.07,
    },
    'actionSteps': <String>['Catat makan harian', 'Evaluasi mingguan'],
  },
  'revisionExplanation': <String, dynamic>{
    'acknowledgedFeedback': 'Sanggahan makan mepet sudah dipahami.',
    'changesMade': <String>[
      'Porsi makan dinaikkan.',
      'Tabungan diturunkan sedikit.',
    ],
    'tradeOffImpact': 'Target impian lebih lambat satu bulan.',
    'constraintNote': 'Tagihan tetap dijaga karena dikunci.',
  },
};

void main() {
  group('GatewayPlannerService.revisePlan', () {
    test(
      '200 OK memparse revisedOption lengkap, explanation, respected lock, kuota, meta, dan memotong revisionHistory maks 3',
      () async {
        Map<String, dynamic>? sentBody;
        final headers = <String, String>{};
        String? sentPath;
        int? lastQuota;

        final client = MockClient((request) async {
          sentPath = request.url.path;
          headers.addAll(request.headers);
          sentBody = Map<String, dynamic>.from(
            jsonDecode(request.body) as Map,
          );
          return http.Response(jsonEncode(_successBody()), 200);
        });
        final service = GatewayPlannerService(
          baseUrl: 'https://example.workers.dev',
          appToken: 'app-tok',
          deviceIdProvider: () async => 'dev-1',
          client: client,
          onQuotaSnapshot: (quota, _) => lastQuota = quota,
        );

        final result = await service.revisePlan(
          input: _input,
          diagnosis: _diag(),
          currentOption: _currentOption(),
          userFeedback: '  Pos   makan terlalu mepet  ',
          revisionHistory: [
            for (var i = 1; i <= 5; i++)
              PlannerRevisionTurn(
                feedback: 'Sanggahan $i',
                summary: 'Ringkasan $i',
              ),
          ],
          mode: AiChatMode.thinking,
        );

        expect(sentPath, '/v1/planner/revise');
        expect(headers['X-App-Token'], 'app-tok');
        expect(headers['X-Device-Id'], 'dev-1');
        expect(lastQuota, 9);

        final option = result.revisedOption;
        expect(option.id, 'balanced');
        expect(option.name, 'Seimbang Revisi');
        expect(option.tagline, 'Lebih longgar untuk makan');
        expect(option.isRecommended, isTrue);
        expect(option.rationale, 'Menyesuaikan porsi makan harian.');
        expect(option.framework?.code, 'ADAPTIVE_50_30_20');
        expect(option.framework?.name, 'Adaptive 50/30/20');
        expect(option.framework?.basis, 'Prinsip pembagian arus kas.');
        expect(option.framework?.whyItFits, 'Cocok dengan sanggahan makan mepet.');
        expect(option.tradeOff, 'Tabungan sedikit lebih lambat.');
        expect(option.rationaleForCategory('makanan'), 'Porsi makan dinaikkan.');
        expect(option.variableWeight, closeTo(0.50, 1e-9));
        expect(option.lifestyleWeight, closeTo(0.15, 1e-9));
        expect(option.savingWeight, closeTo(0.35, 1e-9));
        expect(option.categoryWeights['Makanan'], closeTo(0.45, 1e-9));
        expect(option.actionSteps, ['Catat makan harian', 'Evaluasi mingguan']);
        expect(option.lockedCategories, contains('Tagihan'));

        expect(
          result.revisionExplanation.acknowledgedFeedback,
          'Sanggahan makan mepet sudah dipahami.',
        );
        expect(result.revisionExplanation.changesMade, hasLength(2));
        expect(
          result.revisionExplanation.tradeOffImpact,
          'Target impian lebih lambat satu bulan.',
        );
        expect(
          result.revisionExplanation.constraintNote,
          'Tagihan tetap dijaga karena dikunci.',
        );
        expect(result.respectedLockedCategories, {'Tagihan'});
        expect(result.remainingQuota, 9);
        expect(result.meta?.modeUsed, AiChatMode.thinking);
        expect(result.meta?.isByok, isFalse);

        final body = sentBody!;
        expect(body['mode'], 'thinking');
        expect(body['userFeedback'], 'Pos makan terlalu mepet');
        final core = body['coreInput'] as Map;
        expect(core['monthlyIncome'], 10000000);
        expect(core['diagnosis'], isA<Map>());
        final current = body['currentOption'] as Map;
        expect(current['id'], 'balanced');
        expect(current['title'], isA<String>());
        expect(current['lockedCategories'], ['Tagihan']);
        final weights = current['categoryWeights'] as Map;
        expect(weights.keys, contains('Makanan'));
        final weightSum = weights.values
            .map((e) => (e as num).toDouble())
            .fold<double>(0, (a, b) => a + b);
        expect(weightSum, closeTo(1.0, 1e-6));
        final history = body['revisionHistory'] as List;
        expect(history, hasLength(3));
        expect(history.map((e) => (e as Map)['feedback']), [
          'Sanggahan 3',
          'Sanggahan 4',
          'Sanggahan 5',
        ]);
      },
    );

    test(
      'BYOK meneruskan header provider/model, menjaga remainingQuota null, dan tidak mencatat kuota',
      () async {
        final headers = <String, String>{};
        var quotaCalls = 0;
        final client = MockClient((request) async {
          headers.addAll(request.headers);
          return http.Response(jsonEncode(_successBody(byok: true)), 200);
        });
        final service = GatewayPlannerService(
          baseUrl: 'https://example.workers.dev',
          appToken: 'app-tok',
          deviceIdProvider: () async => 'dev-1',
          client: client,
          getByokConfig:
              () => const ByokConfig(
                provider: ByokProviderType.openrouter,
                apiKey: 'sk-or-test-key',
                customModel: 'openai/gpt-4o-mini',
              ),
          onQuotaSnapshot: (_, _) => quotaCalls++,
        );

        final result = await service.revisePlan(
          input: _input,
          diagnosis: _diag(),
          currentOption: _currentOption(),
          userFeedback: 'Kurangi hiburan, tambah tabungan',
        );

        expect(headers['X-User-Provider'], 'openrouter');
        expect(headers['X-User-Api-Key'], 'sk-or-test-key');
        expect(headers['X-User-Model'], 'openai/gpt-4o-mini');
        expect(result.remainingQuota, isNull);
        expect(result.meta?.isByok, isTrue);
        expect(result.meta?.providerUsed, 'openrouter');
        expect(quotaCalls, 0);
      },
    );

    test(
      '422 OFF_TOPIC_FEEDBACK melempar exception khusus retryable false tanpa mengubah kuota',
      () async {
        var quotaCalls = 0;
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'error': 'OFF_TOPIC_FEEDBACK',
              'code': 'OFF_TOPIC_FEEDBACK',
              'message': 'Sanggahan di luar topik keuangan.',
              'retryable': false,
              'retry_after_seconds': 0,
            }),
            422,
          ),
        );
        final service = GatewayPlannerService(
          baseUrl: 'https://example.workers.dev',
          appToken: 'app-tok',
          deviceIdProvider: () async => 'dev-1',
          client: client,
          onQuotaSnapshot: (_, _) => quotaCalls++,
        );

        await expectLater(
          service.revisePlan(
            input: _input,
            diagnosis: _diag(),
            currentOption: _currentOption(),
            userFeedback: 'Tolong buatkan resep rendang',
          ),
          throwsA(
            isA<PlannerOffTopicFeedbackException>()
                .having((e) => e.retryable, 'retryable', isFalse)
                .having((e) => e.code, 'code', 'OFF_TOPIC_FEEDBACK')
                .having(
                  (e) => e.message,
                  'message',
                  'Sanggahan di luar topik keuangan.',
                ),
          ),
        );
        expect(quotaCalls, 0);
      },
    );

    test(
      '502/503/504/timeout melempar exception retryable',
      () async {
        for (final status in <int>[502, 503, 504]) {
          final client = MockClient(
            (_) async => http.Response(
              jsonEncode(<String, dynamic>{
                'code': 'UPSTREAM_ERROR',
                'message': 'Server AI sedang bermasalah.',
              }),
              status,
            ),
          );
          final service = GatewayPlannerService(
            baseUrl: 'https://example.workers.dev',
            appToken: 'app-tok',
            deviceIdProvider: () async => 'dev-1',
            client: client,
          );
          await expectLater(
            service.revisePlan(
              input: _input,
              diagnosis: _diag(),
              currentOption: _currentOption(),
              userFeedback: 'Pos makan terlalu mepet',
            ),
            throwsA(
              isA<PlannerRevisionException>()
                  .having((e) => e.retryable, 'retryable', isTrue)
                  .having((e) => e.statusCode, 'statusCode', status),
            ),
          );
        }

        final slowClient = MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
          return http.Response('{}', 200);
        });
        final timeoutService = GatewayPlannerService(
          baseUrl: 'https://example.workers.dev',
          appToken: 'app-tok',
          deviceIdProvider: () async => 'dev-1',
          client: slowClient,
          timeout: const Duration(milliseconds: 10),
        );
        await expectLater(
          timeoutService.revisePlan(
            input: _input,
            diagnosis: _diag(),
            currentOption: _currentOption(),
            userFeedback: 'Pos makan terlalu mepet',
          ),
          throwsA(
            isA<PlannerRevisionException>()
                .having((e) => e.retryable, 'retryable', isTrue)
                .having((e) => e.code, 'code', 'CLIENT_TIMEOUT'),
          ),
        );
      },
    );

    test('validasi 3-500 karakter di service menolak tanpa request', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response(jsonEncode(_successBody()), 200);
      });
      final service = GatewayPlannerService(
        baseUrl: 'https://example.workers.dev',
        appToken: 'app-tok',
        deviceIdProvider: () async => 'dev-1',
        client: client,
      );

      await expectLater(
        service.revisePlan(
          input: _input,
          diagnosis: _diag(),
          currentOption: _currentOption(),
          userFeedback: ' ab ',
        ),
        throwsA(
          isA<PlannerRevisionException>().having(
            (e) => e.retryable,
            'retryable',
            isFalse,
          ),
        ),
      );
      await expectLater(
        service.revisePlan(
          input: _input,
          diagnosis: _diag(),
          currentOption: _currentOption(),
          userFeedback: 'x' * 501,
        ),
        throwsA(isA<PlannerRevisionException>()),
      );
      expect(calls, 0);
    });
  });
}
