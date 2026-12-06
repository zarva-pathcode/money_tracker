import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/hive_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('planner_storage_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('FinancialPlanStorageService (Hive)', () {
    test('simpan dan muat active_plan & wizard_draft', () async {
      final storage = FinancialPlanStorageService();
      const input = FinancialPlanCoreInput(monthlyIncome: 7000000);
      final diag = FinancialPlannerEngine.calculateDiagnosis(input);
      final opts = FinancialPlannerEngine.generateStandardPlan(input);
      final profile = FinancialPlanProfile(
        id: 'p1',
        createdAt: DateTime(2026, 12, 6),
        updatedAt: DateTime(2026, 12, 6),
        input: input,
        diagnosis: diag,
        options: opts,
        selectedOptionId: opts.first.id,
        isAiPersonalized: false,
      );

      await storage.saveActivePlan(profile);
      final loaded = await storage.loadActivePlan();
      expect(loaded?.id, 'p1');
      expect(loaded?.options, hasLength(3));

      final draft = FinancialPlanDraft(
        currentStep: 1,
        input: input,
        updatedAt: DateTime(2026, 12, 6),
      );
      await storage.saveDraft(draft);
      final loadedDraft = await storage.loadDraft();
      expect(loadedDraft?.currentStep, 1);
      expect(loadedDraft?.input.monthlyIncome, 7000000);
    });

    test('chaos: entri Hive korup mengembalikan null tanpa crash', () async {
      final storage = FinancialPlanStorageService();
      final box = await Hive.openBox<dynamic>(HiveService.financialPlanBoxName);
      await box.put(FinancialPlanStorageService.activePlanKey, 'rusak');
      await box.put(FinancialPlanStorageService.wizardDraftKey, {'bad': 1});

      expect(await storage.loadActivePlan(), isNull);
      expect(await storage.loadDraft(), isNull);
    });
  });
}
