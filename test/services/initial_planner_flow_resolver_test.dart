import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/financial_plan_storage_service.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/services/initial_planner_flow_resolver.dart';

import '../helpers/fake_hive_service.dart';

class _MemoryPlanStore implements FinancialPlanStore {
  final Map<String, dynamic> data = <String, dynamic>{};

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<dynamic> read(String key) async => data[key];

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    data[key] = Map<String, dynamic>.from(value);
  }
}

FinancialPlanProfile _profile() {
  const input = FinancialPlanCoreInput(monthlyIncome: 8000000);
  final diagnosis = FinancialPlannerEngine.calculateDiagnosis(input);
  return FinancialPlanProfile(
    id: 'plan_lama',
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
    input: input,
    diagnosis: diagnosis,
    options: const <FinancialPlanOption>[],
    selectedOptionId: '',
    isAiPersonalized: false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('InitialPlannerFlowResolver', () {
    test('fresh install diarahkan ke planner', () async {
      final hive = FakeHiveService();
      final resolver = InitialPlannerFlowResolver(
        hiveService: hive,
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
      );

      expect(await resolver.shouldShowPlannerOnboarding(), isTrue);
      expect(
        hive.getSetting(SettingsProvider.initialPlannerFlowCompletedKey, false),
        isFalse,
      );
    });

    test('pengguna lama dengan transaksi otomatis dilewati', () async {
      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'lama',
          title: 'Makan',
          amount: 25000,
          date: DateTime(2026, 12, 1),
          category: 'Makanan',
        ),
      );
      final resolver = InitialPlannerFlowResolver(
        hiveService: hive,
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
      );

      expect(await resolver.shouldShowPlannerOnboarding(), isFalse);
      expect(
        hive.getSetting(SettingsProvider.initialPlannerFlowCompletedKey, false),
        isTrue,
      );
    });

    test('pengguna lama dengan active plan otomatis dilewati', () async {
      final hive = FakeHiveService();
      final storage = FinancialPlanStorageService(store: _MemoryPlanStore());
      await storage.saveActivePlan(_profile());
      final resolver = InitialPlannerFlowResolver(
        hiveService: hive,
        storage: storage,
      );

      expect(await resolver.shouldShowPlannerOnboarding(), isFalse);
      expect(
        hive.getSetting(SettingsProvider.initialPlannerFlowCompletedKey, false),
        isTrue,
      );
    });

    test('flag selesai membuat planner tidak muncul lagi', () async {
      final hive = FakeHiveService();
      await hive.setSetting(
        SettingsProvider.initialPlannerFlowCompletedKey,
        true,
      );
      final resolver = InitialPlannerFlowResolver(
        hiveService: hive,
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
      );

      expect(await resolver.shouldShowPlannerOnboarding(), isFalse);
    });

    test('gagal menandai migrasi tetap tidak menjebak pengguna lama', () async {
      final hive = FakeHiveService();
      await hive.addExpense(
        Expense(
          id: 'lama',
          title: 'Makan',
          amount: 25000,
          date: DateTime(2026, 12, 1),
          category: 'Makanan',
        ),
      );
      hive.resetFailureInjection();
      hive.failAfterWrites = 0;
      final resolver = InitialPlannerFlowResolver(
        hiveService: hive,
        storage: FinancialPlanStorageService(store: _MemoryPlanStore()),
      );

      expect(await resolver.shouldShowPlannerOnboarding(), isFalse);
    });
  });

  group('SettingsProvider flag first-launch', () {
    test('default false, mark membuatnya true dan persisten', () async {
      final hive = FakeHiveService();
      final settings = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );

      expect(settings.hasCompletedInitialPlannerFlow, isFalse);
      await settings.markInitialPlannerFlowCompleted();
      expect(settings.hasCompletedInitialPlannerFlow, isTrue);

      final reloaded = SettingsProvider(
        hiveService: hive,
        notificationPermissionCheck: () async => true,
      );
      expect(reloaded.hasCompletedInitialPlannerFlow, isTrue);
    });
  });
}
