import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/pdf_export_service.dart';
import 'package:money_tracker/utils/constants.dart';

import '../helpers/fake_hive_service.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
  });

  group('AnalysisProvider konsistensi operasional vs Tabungan', () {
    late FakeHiveService hive;
    late ExpenseProvider expenseProvider;
    late AnalysisProvider analysisProvider;

    setUp(() async {
      hive = FakeHiveService();
      final now = DateTime.now();
      await hive.addAllExpenses([
        Expense(
          id: 'inc-1',
          title: 'Gaji',
          amount: 3000000,
          date: DateTime(now.year, now.month, 1),
          category: 'Gaji',
          type: 'income',
        ),
        Expense(
          id: 'exp-1',
          title: 'Makan',
          amount: 250000,
          date: DateTime(now.year, now.month, 2),
          category: 'Makanan',
          type: 'expense',
        ),
        Expense(
          id: 'sav-in',
          title: 'Tabungan: Motor',
          amount: 500000,
          date: DateTime(now.year, now.month, 3),
          category: 'Tabungan',
          type: 'expense',
          planId: 'p1',
        ),
        Expense(
          id: 'sav-out',
          title: 'Penarikan: Motor',
          amount: 200000,
          date: DateTime(now.year, now.month, 4),
          category: 'Tabungan',
          type: 'income',
          planId: 'p1',
        ),
      ]);
      expenseProvider = ExpenseProvider(hiveService: hive);
      expenseProvider.setMonthFilter(MonthFilter.values[now.month - 1]);
      analysisProvider = AnalysisProvider(expenseProvider: expenseProvider);
    });

    test('Tabungan tidak mengotori angka operasional bulanan, periode, maupun tahunan',
        () {
      final now = DateTime.now();
      expect(analysisProvider.filteredOperationalIncome, 3000000);
      expect(analysisProvider.filteredOperationalExpenses, 250000);
      expect(analysisProvider.getPeriodIncome(1), 3000000);
      expect(analysisProvider.getPeriodExpenses(1), 250000);

      final monthlyExp = analysisProvider.getMonthlyExpenseTotals(now.year);
      final monthlyInc = analysisProvider.getMonthlyIncomeTotals(now.year);
      expect(monthlyExp[now.month], 250000);
      expect(monthlyInc[now.month], 3000000);

      // Jumlah potongan donut harus persis sama dengan filteredOperationalExpenses
      final chartTotal = analysisProvider
          .getCategoryDataForChart()
          .values
          .fold<double>(0, (s, v) => s + v);
      expect(chartTotal, analysisProvider.filteredOperationalExpenses);
    });
  });

  group('PdfExportService chaos & sanitasi', () {
    test('sanitizePdfText membersihkan emoji non-WinAnsi dan menjaga ASCII', () {
      expect(PdfExportService.sanitizePdfText('Kopi ☕ Susu 🏍️'), 'Kopi Susu');
      expect(PdfExportService.sanitizePdfText('☕🎉'), '-');
      expect(PdfExportService.sanitizePdfText(''), '');
    });

    test('buildReportBytes aman saat data kosong total (0 transaksi, 0 goal)',
        () async {
      final bytes = await PdfExportService.buildReportBytes(
        allExpenses: const [],
        filteredExpenses: const [],
        plans: const [],
        periodStartDay: 1,
      );

      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    });

    test('buildReportBytes aman dengan goal targetAmount=0 & judul ber-emoji',
        () async {
      final now = DateTime(2026, 11, 10, 12);
      final bytes = await PdfExportService.buildReportBytes(
        allExpenses: [
          Expense(
            id: 'e1',
            title: 'Ngopi ☕ Bareng 🎉',
            amount: 45000,
            date: now,
            category: 'Makanan',
            type: 'expense',
          ),
        ],
        filteredExpenses: [
          Expense(
            id: 'e1',
            title: 'Ngopi ☕ Bareng 🎉',
            amount: 45000,
            date: now,
            category: 'Makanan',
            type: 'expense',
          ),
        ],
        plans: [
          PlanItem(
            id: 'p1',
            title: 'Liburan ✈️ Jepang',
            targetAmount: 0,
            currentAmount: 100000,
            colorValue: 0xFF2196F3,
            iconCodePoint: 0xe800,
          ),
        ],
        periodStartDay: 1,
      );

      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    });
  });
}
