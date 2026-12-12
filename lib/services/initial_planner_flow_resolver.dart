import '../utils/app_logger.dart';
import 'financial_plan_storage_service.dart';
import 'hive_service.dart';

/// Menentukan apakah alur Financial Planner awal perlu ditampilkan.
///
/// Pengguna lama yang baru memperbarui aplikasi tidak boleh dipaksa mengisi
/// wizard: keberadaan rencana aktif atau data keuangan lama dianggap sebagai
/// sinyal bahwa alur awal sudah tidak relevan.
class InitialPlannerFlowResolver {
  InitialPlannerFlowResolver({
    required HiveService hiveService,
    required FinancialPlanStorageService storage,
  }) : _hiveService = hiveService,
       _storage = storage;

  static const String completionKey = 'initial_planner_flow_completed';

  final HiveService _hiveService;
  final FinancialPlanStorageService _storage;

  bool get isCompleted {
    try {
      return _hiveService.getSetting(completionKey, false);
    } catch (error, stackTrace) {
      AppLogger.warn('PLANNER', 'Gagal membaca flag alur planner awal', error);
      AppLogger.debug('PLANNER', stackTrace.toString());
      return false;
    }
  }

  /// `true` hanya untuk instalasi yang benar-benar belum memiliki data.
  Future<bool> shouldShowPlannerOnboarding() async {
    if (isCompleted) return false;

    bool hasExistingData;
    try {
      final activePlan = await _storage.loadActivePlan();
      hasExistingData =
          activePlan != null ||
          _hiveService.getAllExpenses().isNotEmpty ||
          _hiveService.getAllPlans().isNotEmpty ||
          _hiveService.getAllBudgets().isNotEmpty;
    } catch (error, stackTrace) {
      // Gagal membaca data lama: pilih aman dengan tidak menampilkan wizard.
      AppLogger.warn(
        'PLANNER',
        'Gagal memeriksa data lama, alur awal dilewati',
        error,
      );
      AppLogger.debug('PLANNER', stackTrace.toString());
      hasExistingData = true;
    }

    if (hasExistingData) {
      await _markCompletedSafely();
      return false;
    }
    return true;
  }

  Future<void> markCompleted() async {
    await _hiveService.setSetting(completionKey, true);
  }

  Future<void> _markCompletedSafely() async {
    try {
      await markCompleted();
    } catch (error, stackTrace) {
      AppLogger.warn(
        'PLANNER',
        'Gagal menandai alur planner awal selesai',
        error,
      );
      AppLogger.debug('PLANNER', stackTrace.toString());
    }
  }
}
