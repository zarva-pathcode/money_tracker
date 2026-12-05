import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/budget_item.dart';
import '../models/expense.dart';
import '../models/plan_item.dart';
import '../utils/app_logger.dart';

class ExportService {
  /// Membangun string JSON envelope v2 (expenses + plans + budgets).
  static String buildJsonString(
    List<Expense> expenses, {
    List<PlanItem> plans = const [],
    List<BudgetItem> budgets = const [],
    DateTime? exportedAt,
  }) {
    final payload = <String, dynamic>{
      'version': 2,
      'appName': 'MoneyTracker',
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'expenses': expenses.map((e) => e.toMap()).toList(),
      'plans': plans.map((p) => p.toMap()).toList(),
      'budgets': budgets.map((b) => b.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Membangun string CSV dengan kolom lengkap (termasuk Tipe & PlanId).
  static String buildCsvString(List<Expense> expenses) {
    final List<List<dynamic>> csvData = [
      [
        'ID',
        'Judul',
        'Jumlah',
        'Tanggal',
        'Kategori',
        'Waktu',
        'Tipe',
        'PlanId',
      ],
      ...expenses.map(
        (expense) => [
          expense.id,
          expense.title,
          expense.amount,
          DateFormat('yyyy-MM-dd').format(expense.date),
          expense.category,
          DateFormat('HH:mm:ss').format(expense.date),
          expense.type,
          expense.planId ?? '',
        ],
      ),
    ];
    return const ListToCsvConverter().convert(csvData);
  }

  /// Ekspor ke JSON (backup lengkap) di Scoped Storage lalu bagikan via OS share sheet.
  static Future<String> exportToJson(
    List<Expense> expenses, {
    List<PlanItem> plans = const [],
    List<BudgetItem> budgets = const [],
    bool share = true,
  }) async {
    final exportDir = await _getOrCreateExportDirectory();
    final fileName = _generateFileName('backup_keuangan', 'json');
    final file = File('${exportDir.path}/$fileName');

    final jsonString = buildJsonString(
      expenses,
      plans: plans,
      budgets: budgets,
    );
    await file.writeAsString(jsonString, encoding: utf8);

    if (share) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Backup Money Tracker (JSON)',
        ),
      );
    }
    return file.path;
  }

  /// Ekspor ke CSV di Scoped Storage lalu bagikan via OS share sheet.
  static Future<String> exportToCsv(
    List<Expense> expenses, {
    bool share = true,
  }) async {
    final exportDir = await _getOrCreateExportDirectory();
    final fileName = _generateFileName('pengeluaran', 'csv');
    final file = File('${exportDir.path}/$fileName');

    final csvString = buildCsvString(expenses);
    await file.writeAsString(csvString, encoding: utf8);

    if (share) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Ekspor Transaksi Money Tracker (CSV)',
        ),
      );
    }
    return file.path;
  }

  static Future<Directory> _getOrCreateExportDirectory() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final exportDir = Directory('${baseDir.path}/exports');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }

  static String _generateFileName(String prefix, String extension) {
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    return '${prefix}_$timestamp.$extension';
  }

  static Future<List<File>> getExportFiles() async {
    try {
      final exportDir = await _getOrCreateExportDirectory();
      if (await exportDir.exists()) {
        final files = exportDir.listSync();
        return files.whereType<File>().toList()..sort(
          (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
        );
      }
      return [];
    } catch (e) {
      AppLogger.warn('EXPORT', 'Gagal membaca daftar file ekspor', e);
      return [];
    }
  }

  static Future<void> cleanupOldExports({int keepLast = 10}) async {
    try {
      final files = await getExportFiles();
      if (files.length > keepLast) {
        for (int i = keepLast; i < files.length; i++) {
          await files[i].delete();
        }
      }
    } catch (e) {
      AppLogger.warn('EXPORT', 'Gagal membersihkan file ekspor lama', e);
    }
  }
}
