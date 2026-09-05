import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import '../models/budget_item.dart';
import '../models/expense.dart';
import '../models/plan_item.dart';

/// Hasil impor JSON — envelope v2 berisi expenses + plans + budgets.
/// Untuk file lama (List v1) hanya expenses yang terisi.
class ImportResult {
  final List<Expense> expenses;
  final List<PlanItem> plans;
  final List<BudgetItem> budgets;

  const ImportResult({
    required this.expenses,
    required this.plans,
    required this.budgets,
  });

  bool get isEmpty => expenses.isEmpty && plans.isEmpty && budgets.isEmpty;
}

class ImportService {
  // Import dari JSON — dukung 2 format:
  // v1 legacy: [...] (List<Expense>)
  // v2 envelope: {"version":2,"expenses":[...],"plans":[...],"budgets":[...]}
  static Future<ImportResult> importFromJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      throw Exception('Tidak ada file yang dipilih');
    }

    final file = result.files.first;
    String content;
    if (file.bytes != null) {
      content = String.fromCharCodes(file.bytes!);
    } else if (file.path != null) {
      content = await File(file.path!).readAsString();
    } else {
      throw Exception('Gagal membaca file');
    }

    try {
      final decoded = jsonDecode(content);

      // Legacy v1: root adalah List
      if (decoded is List) {
        final expenses = <Expense>[];
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            try {
              expenses.add(Expense.fromMap(item));
            } catch (_) {}
          } else if (item is Map) {
            try {
              expenses.add(Expense.fromMap(Map<String, dynamic>.from(item)));
            } catch (_) {}
          }
        }
        return ImportResult(expenses: expenses, plans: const [], budgets: const []);
      }

      // Envelope v2: root adalah Map
      if (decoded is Map) {
        final map = decoded is Map<String, dynamic>
            ? decoded
            : Map<String, dynamic>.from(decoded);

        final expenses = <Expense>[];
        final plans = <PlanItem>[];
        final budgets = <BudgetItem>[];

        final rawExpenses = map['expenses'];
        if (rawExpenses is List) {
          for (final item in rawExpenses) {
            if (item is Map<String, dynamic>) {
              try {
                expenses.add(Expense.fromMap(item));
              } catch (_) {}
            } else if (item is Map) {
              try {
                expenses.add(Expense.fromMap(Map<String, dynamic>.from(item)));
              } catch (_) {}
            }
          }
        }

        final rawPlans = map['plans'];
        if (rawPlans is List) {
          for (final item in rawPlans) {
            if (item is Map<String, dynamic>) {
              try {
                plans.add(PlanItem.fromMap(item));
              } catch (_) {}
            } else if (item is Map) {
              try {
                plans.add(PlanItem.fromMap(Map<String, dynamic>.from(item)));
              } catch (_) {}
            }
          }
        }

        final rawBudgets = map['budgets'];
        if (rawBudgets is List) {
          for (final item in rawBudgets) {
            if (item is Map<String, dynamic>) {
              try {
                budgets.add(BudgetItem.fromMap(item));
              } catch (_) {}
            } else if (item is Map) {
              try {
                budgets.add(BudgetItem.fromMap(Map<String, dynamic>.from(item)));
              } catch (_) {}
            }
          }
        }

        // Fallback: jika map tidak punya key expenses/plans/budgets tapi file
        // sebenarnya adalah single expense object — anggap tidak valid
        if (expenses.isEmpty && plans.isEmpty && budgets.isEmpty) {
          // Coba anggap map itu sendiri adalah satu Expense (edge case)
          // jangan throw — kembalikan kosong agar caller bisa tampilkan error
        }

        return ImportResult(expenses: expenses, plans: plans, budgets: budgets);
      }

      throw Exception('Format JSON tidak dikenali');
    } catch (e) {
      // Jika e sudah Exception dengan pesan format, teruskan
      if (e.toString().contains('Format file tidak valid')) rethrow;
      throw Exception('Format file tidak valid: $e');
    }
  }

  // Import dari CSV — hanya transaksi
  static Future<List<Expense>> importFromCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('Tidak ada file yang dipilih');
      }

      final file = result.files.first;
      String content;
      if (file.bytes != null) {
        content = String.fromCharCodes(file.bytes!);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString();
      } else {
        throw Exception('Gagal membaca file');
      }

      try {
        final csvData = const CsvToListConverter().convert(content);
        final expenses = <Expense>[];

        for (int i = 1; i < csvData.length; i++) {
          final row = csvData[i];
          if (row.length >= 5) {
            final expense = Expense(
              id: row[0].toString(),
              title: row[1].toString(),
              amount: double.tryParse(row[2].toString()) ?? 0,
              date: DateTime.tryParse(row[3].toString()) ?? DateTime.now(),
              category: row[4].toString(),
            );
            expenses.add(expense);
          }
        }

        return expenses;
      } catch (e) {
        throw Exception('Format CSV tidak valid: $e');
      }
    } catch (e) {
      // Jangan double-wrap jika sudah Exception dengan pesan yang jelas
      if (e.toString().contains('Tidak ada file') ||
          e.toString().contains('Format CSV')) {
        rethrow;
      }
      throw Exception('Gagal mengimpor: $e');
    }
  }
}
