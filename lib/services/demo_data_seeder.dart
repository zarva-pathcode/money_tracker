import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../models/budget_item.dart';
import '../models/expense.dart';
import '../models/plan_item.dart';
import '../utils/constants.dart';
import 'hive_service.dart';

/// Pengisi data demo untuk pengembangan.
///
/// Hanya berjalan saat aplikasi dijalankan dengan:
/// `--dart-define=SEED_DEMO_DATA=true`.
/// Tambahkan `--dart-define=SEED_DEMO_DATA_RESET=true` untuk mengganti data
/// yang sudah ada. Tanpa reset, seeding dilewati bila sudah ada transaksi.
class DemoDataSeeder {
  const DemoDataSeeder._();

  static Future<void> seedIfEnabled(
    HiveService hiveService, {
    DateTime? now,
  }) async {
    if (!kDebugMode) return;
    const enabled = bool.fromEnvironment('SEED_DEMO_DATA');
    if (!enabled) return;

    const reset = bool.fromEnvironment('SEED_DEMO_DATA_RESET');
    const force = bool.fromEnvironment('SEED_DEMO_DATA_FORCE');
    if (reset && !force) {
      final alreadyApplied = hiveService.getSetting('demo_seed_applied', false);
      if (alreadyApplied) {
        debugPrint('[DEMO] Seed sudah pernah diterapkan; reset dilewati.');
        return;
      }
    }
    if (!reset && hiveService.getAllExpenses().isNotEmpty) {
      debugPrint('[DEMO] Data transaksi sudah ada; seeding dilewati.');
      return;
    }

    await seed(hiveService, now: now, reset: reset);
  }

  static Future<void> seed(
    HiveService hiveService, {
    DateTime? now,
    bool reset = true,
  }) async {
    final DateTime anchor = now ?? DateTime.now();
    final DateTime endOfToday = DateTime(
      anchor.year,
      anchor.month,
      anchor.day,
      23,
      59,
      59,
    );

    if (reset) {
      await hiveService.clearAllExpenses();
      await hiveService.clearAllPlans();
      await hiveService.clearAllBudgets();
      await hiveService.clearAllSubscriptions();
      await hiveService.clearAllWordCorrections();
      await hiveService.clearAllSettings();
    }

    final plans = _plans();
    final expenses = _expenses(endOfToday);
    final budgets = _budgets();

    await hiveService.addAllPlans(plans);
    await hiveService.addAllExpenses(expenses);
    await hiveService.addAllBudgets(budgets);

    await hiveService.setSetting('hasSeenOnboarding', false);
    await hiveService.setSetting('period_start_day', 25);
    await hiveService.setSetting('hide_amount', false);
    await hiveService.setSetting('budget_alerts_enabled', true);
    await hiveService.setSetting('demo_seed_applied', true);
    await hiveService.setSetting(
      'reminders_list',
      jsonEncode([
        {
          'id': 101,
          'label': 'Catat Pengeluaran Pagi',
          'isActive': true,
          'hour': 8,
          'minute': 0,
        },
        {
          'id': 102,
          'label': 'Rekap Keuangan Malam',
          'isActive': true,
          'hour': 21,
          'minute': 0,
        },
      ]),
    );

    debugPrint(
      '[DEMO] Seeding selesai: ${expenses.length} transaksi, '
      '${plans.length} target, ${budgets.length} anggaran.',
    );
  }

  static List<PlanItem> _plans() {
    final now = DateTime.now();
    return [
      PlanItem(
        id: 'demo-plan-dana-darurat',
        title: 'Dana Darurat',
        targetAmount: 30000000,
        currentAmount: 6000000,
        colorValue: 0xFF10B981,
        iconCodePoint: FontAwesomeIcons.piggyBank.codePoint,
        targetDate: DateTime(now.year + 1, 6, 30),
      ),
      PlanItem(
        id: 'demo-plan-liburan-bali',
        title: 'Liburan Bali',
        targetAmount: 15000000,
        currentAmount: 3750000,
        colorValue: 0xFF38BDF8,
        iconCodePoint: FontAwesomeIcons.plane.codePoint,
        targetDate: DateTime(now.year + 1, 3, 31),
      ),
      PlanItem(
        id: 'demo-plan-laptop',
        title: 'Laptop Baru',
        targetAmount: 20000000,
        currentAmount: 2000000,
        colorValue: 0xFF2563FF,
        iconCodePoint: FontAwesomeIcons.laptop.codePoint,
        targetDate: DateTime(now.year + 1, 9, 30),
      ),
    ];
  }

  static List<BudgetItem> _budgets() {
    return [
      BudgetItem(
        id: 'demo-budget-makanan',
        category: 'Makanan',
        limitAmount: 4000000,
        threshold: 80,
      ),
      BudgetItem(
        id: 'demo-budget-transportasi',
        category: 'Transportasi',
        limitAmount: 1800000,
        threshold: 80,
      ),
      BudgetItem(
        id: 'demo-budget-tagihan',
        category: 'Tagihan',
        limitAmount: 5000000,
        threshold: 80,
      ),
      BudgetItem(
        id: 'demo-budget-hiburan',
        category: 'Hiburan',
        limitAmount: 200000,
        threshold: 80,
      ),
      BudgetItem(
        id: 'demo-budget-belanja',
        category: 'Belanja',
        limitAmount: 1200000,
        threshold: 80,
      ),
      BudgetItem(
        id: 'demo-budget-kesehatan',
        category: 'Kesehatan',
        limitAmount: 1000000,
        threshold: 80,
      ),
      BudgetItem(
        id: 'demo-budget-lainnya',
        category: 'Lainnya',
        limitAmount: 700000,
        threshold: 80,
      ),
    ];
  }

  static List<Expense> _expenses(DateTime endOfToday) {
    final anchor = DateTime(endOfToday.year, endOfToday.month, endOfToday.day);
    final rows = <Expense>[];
    var sequence = 0;

    void add({
      required int monthOffset,
      required int day,
      required String title,
      required double amount,
      required String category,
      String type = 'expense',
      String? planId,
      int hour = 9,
    }) {
      final date = DateTime(
        anchor.year,
        anchor.month + monthOffset,
        day,
        hour,
        sequence.isEven ? 15 : 40,
      );
      if (date.isAfter(endOfToday)) return;

      rows.add(
        Expense(
          id:
              'demo-${date.year}${date.month.toString().padLeft(2, '0')}'
              '${date.day.toString().padLeft(2, '0')}-${sequence++}',
          title: title,
          amount: amount,
          date: date,
          category: category,
          type: type,
          planId: planId,
        ),
      );
    }

    for (var offset = -5; offset <= 0; offset++) {
      final monthDate = DateTime(anchor.year, anchor.month + offset, 1);
      final monthName = Constants.months[monthDate.month - 1];

      // Pemasukan utama dan sampingan
      add(
        monthOffset: offset,
        day: 25,
        title: 'Gaji Bulanan $monthName',
        amount: 12500000,
        category: 'Gaji',
        type: 'income',
        hour: 8,
      );
      add(
        monthOffset: offset,
        day: 10,
        title: 'Proyek Freelance',
        amount: 2500000,
        category: 'Lainnya',
        type: 'income',
        hour: 14,
      );
      if (offset == -4) {
        add(
          monthOffset: offset,
          day: 15,
          title: 'Bonus Proyek',
          amount: 1750000,
          category: 'Bonus',
          type: 'income',
          hour: 10,
        );
      }
      if (offset == -3) {
        add(
          monthOffset: offset,
          day: 20,
          title: 'Dividen Reksadana',
          amount: 350000,
          category: 'Investasi',
          type: 'income',
          hour: 11,
        );
      }

      // Tagihan bulanan
      add(
        monthOffset: offset,
        day: 1,
        title: 'Sewa Kos $monthName',
        amount: 3200000,
        category: 'Tagihan',
        hour: 8,
      );
      add(
        monthOffset: offset,
        day: 5,
        title: 'Internet $monthName',
        amount: 450000,
        category: 'Tagihan',
      );
      add(
        monthOffset: offset,
        day: 10,
        title: 'Listrik $monthName',
        amount: 380000,
        category: 'Tagihan',
      );
      add(
        monthOffset: offset,
        day: 15,
        title: 'Air $monthName',
        amount: 120000,
        category: 'Tagihan',
      );
      add(
        monthOffset: offset,
        day: 20,
        title: 'Pulsa $monthName',
        amount: 100000,
        category: 'Tagihan',
      );

      // Belanja dapur mingguan
      final groceryTitles = [
        'Belanja Bulanan',
        'Sayur & Buah',
        'Beras & Sembako',
        'Belanja Mingguan',
      ];
      final groceryAmounts = [525000.0, 480000.0, 610000.0, 550000.0];
      for (var i = 0; i < 4; i++) {
        add(
          monthOffset: offset,
          day: 3 + (i * 7),
          title: groceryTitles[i],
          amount: groceryAmounts[i],
          category: 'Makanan',
        );
      }

      // Transportasi mingguan
      final transportTitles = [
        'Isi Bensin',
        'Ojek Online',
        'Servis Motor',
        'Parkir & Tol',
      ];
      final transportAmounts = [300000.0, 275000.0, 325000.0, 290000.0];
      for (var i = 0; i < 4; i++) {
        add(
          monthOffset: offset,
          day: 4 + (i * 7),
          title: transportTitles[i],
          amount: transportAmounts[i],
          category: 'Transportasi',
        );
      }

      // Makan di luar
      final mealTitles = [
        'Makan di Luar',
        'Kopi & Camilan',
        'Makan Siang Kantor',
        'Makan Malam',
      ];
      final mealAmounts = [185000.0, 220000.0, 165000.0, 245000.0];
      for (var i = 0; i < 4; i++) {
        add(
          monthOffset: offset,
          day: 6 + (i * 7),
          title: mealTitles[i],
          amount: mealAmounts[i],
          category: 'Makanan',
        );
      }

      // Langganan yang memang berulang tiap bulan
      add(
        monthOffset: offset,
        day: 4,
        title: 'Netflix',
        amount: 186000,
        category: 'Hiburan',
      );
      add(
        monthOffset: offset,
        day: 8,
        title: 'Spotify Premium',
        amount: 54990,
        category: 'Hiburan',
      );
      add(
        monthOffset: offset,
        day: 12,
        title: 'iCloud 200GB',
        amount: 15000,
        category: 'Tagihan',
      );

      // Hiburan sesekali (3 bulan)
      if (offset == -5 || offset == -3 || offset == -1) {
        add(
          monthOffset: offset,
          day: 14,
          title: 'Nonton Bioskop',
          amount: 250000,
          category: 'Hiburan',
        );
      }

      // Kesehatan sesekali (2 bulan)
      if (offset == -4 || offset == -2) {
        add(
          monthOffset: offset,
          day: 18,
          title: 'Konsultasi Dokter',
          amount: offset == -4 ? 300000 : 450000,
          category: 'Kesehatan',
        );
      }

      // Belanja non-rutin dengan judul berbeda agar tidak terdeteksi langganan
      final shoppingTitles = [
        'Sepatu Lari',
        'Kemeja Kerja',
        'Perlengkapan Dapur',
        'Tas Kerja',
        'Jaket',
        'Hadiah Keluarga',
      ];
      final shoppingAmounts = [
        650000.0,
        350000.0,
        475000.0,
        525000.0,
        420000.0,
        300000.0,
      ];
      final shoppingIndex = offset + 5;
      if (shoppingIndex >= 0 && shoppingIndex < shoppingTitles.length) {
        add(
          monthOffset: offset,
          day: 22,
          title: shoppingTitles[shoppingIndex],
          amount: shoppingAmounts[shoppingIndex],
          category: 'Belanja',
        );
      }

      // Alokasi tabungan: selalu expense Tabungan + planId (ledger setup)
      add(
        monthOffset: offset,
        day: 26,
        title: 'Setoran: Dana Darurat',
        amount: 1500000,
        category: 'Tabungan',
        planId: 'demo-plan-dana-darurat',
      );
      add(
        monthOffset: offset,
        day: 27,
        title: 'Setoran: Liburan Bali',
        amount: 750000,
        category: 'Tabungan',
        planId: 'demo-plan-liburan-bali',
      );
      if (offset >= -4) {
        add(
          monthOffset: offset,
          day: 28,
          title: 'Setoran: Laptop Baru',
          amount: 500000,
          category: 'Tabungan',
          planId: 'demo-plan-laptop',
        );
      }

      // Satu penarikan tabungan untuk menguji arah kas sebaliknya
      if (offset == -1) {
        add(
          monthOffset: offset,
          day: 10,
          title: 'Penarikan: Dana Darurat',
          amount: 1500000,
          category: 'Tabungan',
          type: 'income',
          planId: 'demo-plan-dana-darurat',
          hour: 16,
        );
      }
    }

    rows.sort((a, b) => a.date.compareTo(b.date));
    return rows;
  }

  /// Dipakai test untuk memastikan saldo plan konsisten dengan ledger.
  static double planLedgerBalance(List<Expense> expenses, String planId) {
    return expenses
        .where((e) => e.planId == planId && e.category == 'Tabungan')
        .fold<double>(
          0,
          (sum, e) => sum + (e.type == 'expense' ? e.amount : -e.amount),
        );
  }
}
