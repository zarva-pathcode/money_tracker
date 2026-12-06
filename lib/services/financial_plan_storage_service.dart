import 'package:hive/hive.dart';

import '../models/financial_plan.dart';
import '../utils/app_logger.dart';
import 'hive_service.dart';

/// Abstraksi store Hive untuk profil & draf rencana keuangan.
abstract interface class FinancialPlanStore {
  Future<dynamic> read(String key);
  Future<void> write(String key, Map<String, dynamic> value);
  Future<void> delete(String key);
}

/// Implementasi Hive pada box khusus `financial_plan_storage`.
class HiveFinancialPlanStore implements FinancialPlanStore {
  const HiveFinancialPlanStore({
    this.boxName = HiveService.financialPlanBoxName,
  });

  final String boxName;

  Future<Box<dynamic>> _openBox() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<dynamic>(boxName);
    }
    return Hive.openBox<dynamic>(boxName);
  }

  @override
  Future<dynamic> read(String key) async {
    final box = await _openBox();
    return box.get(key);
  }

  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    final box = await _openBox();
    await box.put(key, value);
  }

  @override
  Future<void> delete(String key) async {
    final box = await _openBox();
    await box.delete(key);
  }
}

/// Menyimpan `active_plan` dan `wizard_draft` secara offline-first di Hive.
///
/// Tahan terhadap data korup: bila parsing gagal, entri bermasalah dicatat
/// ke log dan mengembalikan `null` tanpa membuat aplikasi crash.
class FinancialPlanStorageService {
  static const String activePlanKey = 'active_plan';
  static const String wizardDraftKey = 'wizard_draft';

  FinancialPlanStorageService({FinancialPlanStore? store})
    : _store = store ?? const HiveFinancialPlanStore();

  final FinancialPlanStore _store;

  Future<FinancialPlanProfile?> loadActivePlan() async {
    try {
      final raw = await _store.read(activePlanKey);
      if (raw == null) return null;
      if (raw is! Map) {
        throw const FormatException('active_plan bukan Map.');
      }
      return FinancialPlanProfile.fromStorageMap(raw);
    } catch (error) {
      AppLogger.warn('PLANNER', 'active_plan korup, diabaikan', error);
      return null;
    }
  }

  Future<void> saveActivePlan(FinancialPlanProfile profile) async {
    await _store.write(activePlanKey, profile.toStorageMap());
  }

  Future<void> clearActivePlan() async {
    await _store.delete(activePlanKey);
  }

  Future<FinancialPlanDraft?> loadDraft() async {
    try {
      final raw = await _store.read(wizardDraftKey);
      if (raw == null) return null;
      if (raw is! Map) {
        throw const FormatException('wizard_draft bukan Map.');
      }
      return FinancialPlanDraft.fromStorageMap(raw);
    } catch (error) {
      AppLogger.warn('PLANNER', 'wizard_draft korup, diabaikan', error);
      return null;
    }
  }

  Future<void> saveDraft(FinancialPlanDraft draft) async {
    await _store.write(wizardDraftKey, draft.toStorageMap());
  }

  Future<void> clearDraft() async {
    await _store.delete(wizardDraftKey);
  }
}
