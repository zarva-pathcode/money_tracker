import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../models/plan_item.dart';
import '../models/budget_item.dart';

class ExportService {
  // Export ke JSON — backup lengkap (expenses + plans + budgets) dengan format envelope v2.
  // Tetap kompatibel saat impor: file lama berbentuk List (v1) masih bisa dibaca.
  static Future<String> exportToJson(
    List<Expense> expenses, {
    List<PlanItem> plans = const [],
    List<BudgetItem> budgets = const [],
  }) async {
    try {
      final status = await _requestStoragePermission();
      if (!status) {
        throw Exception('Izin akses penyimpanan diperlukan untuk ekspor data');
      }

      final exportDir = await _getOrCreateExportDirectory();
      final fileName = _generateFileName('json');
      final file = File('${exportDir.path}/$fileName');

      // Envelope v2 — selalu tulis plans & budgets agar backup lengkap.
      final payload = <String, dynamic>{
        'version': 2,
        'appName': 'MoneyTracker',
        'exportedAt': DateTime.now().toIso8601String(),
        'expenses': expenses.map((e) => e.toMap()).toList(),
        'plans': plans.map((p) => p.toMap()).toList(),
        'budgets': budgets.map((b) => b.toMap()).toList(),
      };
      final jsonString = const JsonEncoder.withIndent('  ').convert(payload);

      await file.writeAsString(jsonString);
      return file.path;
    } catch (e) {
      throw Exception('Gagal mengekspor: $e');
    }
  }

  // Export ke CSV — hanya transaksi (tidak ada representasi plans/budgets yang bermakna di CSV)
  static Future<String> exportToCsv(List<Expense> expenses) async {
    try {
      final status = await _requestStoragePermission();
      if (!status) {
        throw Exception('Izin akses penyimpanan diperlukan untuk ekspor data');
      }

      final exportDir = await _getOrCreateExportDirectory();
      final fileName = _generateFileName('csv');
      final file = File('${exportDir.path}/$fileName');

      final List<List<dynamic>> csvData = [
        ['ID', 'Judul', 'Jumlah', 'Tanggal', 'Kategori', 'Waktu'],
        ...expenses
            .map(
              (expense) => [
                expense.id,
                expense.title,
                expense.amount,
                DateFormat('yyyy-MM-dd').format(expense.date),
                expense.category,
                DateFormat('HH:mm:ss').format(expense.date),
              ],
            )
            .toList(),
      ];

      final csvString = const ListToCsvConverter().convert(csvData);
      await file.writeAsString(csvString);
      return file.path;
    } catch (e) {
      throw Exception('Gagal mengekspor: $e');
    }
  }

  static Future<Directory> _getOrCreateExportDirectory() async {
    const exportPath = "/storage/emulated/0/MoneyTracker Export";
    final exportDir = Directory(exportPath);
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir;
  }

  static String _generateFileName(String extension) {
    final now = DateTime.now();
    final dateFormat = DateFormat('yyyyMMdd_HHmmss');
    final timestamp = dateFormat.format(now);
    return 'pengeluaran_$timestamp.$extension';
  }

  static Future<bool> _requestStoragePermission() async {
    try {
      if (Platform.isAndroid) {
        final status = await Permission.manageExternalStorage.status;
        if (status.isGranted) return true;
        if (status.isPermanentlyDenied) {
          await openAppSettings();
          return false;
        }
        final result = await Permission.manageExternalStorage.request();
        return result.isGranted;
      } else {
        final status = await Permission.storage.status;
        if (status.isGranted) return true;
        final result = await Permission.storage.request();
        return result.isGranted;
      }
    } catch (e) {
      return false;
    }
  }

  static Future<List<File>> getExportFiles() async {
    try {
      final exportDir = await _getOrCreateExportDirectory();
      if (await exportDir.exists()) {
        final files = exportDir.listSync();
        return files.whereType<File>().toList()
          ..sort(
            (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
          );
      }
      return [];
    } catch (e) {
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
    } catch (e) {}
  }
}
