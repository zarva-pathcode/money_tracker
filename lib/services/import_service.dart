import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import '../models/budget_item.dart';
import '../models/expense.dart';
import '../models/plan_item.dart';
import '../utils/app_logger.dart';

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
  static const _uuid = Uuid();

  /// Menghapus UTF-8 BOM di awal string jika ada.
  static String stripBom(String text) {
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  }

  /// Mendekode bytes file sebagai UTF-8 dengan aman dan menghapus BOM.
  static String decodeFileBytes(List<int> bytes) {
    return stripBom(utf8.decode(bytes, allowMalformed: true));
  }

  /// Memilih & mengurai file JSON backup (v1 atau v2).
  /// Mengembalikan `null` jika pengguna membatalkan pemilih file.
  static Future<ImportResult?> importFromJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    final String content;
    if (file.bytes != null) {
      content = decodeFileBytes(file.bytes!);
    } else if (file.path != null) {
      content = stripBom(await File(file.path!).readAsString(encoding: utf8));
    } else {
      throw const FormatException('Gagal membaca konten file');
    }

    return parseJsonContent(content);
  }

  /// Memilih & mengurai file CSV transaksi.
  /// Mengembalikan `null` jika pengguna membatalkan pemilih file.
  static Future<List<Expense>?> importFromCsv() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      allowMultiple: false,
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final file = result.files.first;
    final String content;
    if (file.bytes != null) {
      content = decodeFileBytes(file.bytes!);
    } else if (file.path != null) {
      content = stripBom(await File(file.path!).readAsString(encoding: utf8));
    } else {
      throw const FormatException('Gagal membaca konten file');
    }

    return parseCsvContent(content);
  }

  /// Mengurai string JSON backup (v1 List atau v2 Envelope Map).
  static ImportResult parseJsonContent(String content) {
    final cleaned = stripBom(content).trim();
    if (cleaned.isEmpty) {
      throw const FormatException('File JSON kosong');
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(cleaned);
    } catch (e) {
      AppLogger.warn('IMPORT', 'JSON backup tidak valid', e);
      throw const FormatException('Format JSON tidak valid');
    }

    // Legacy v1: root adalah List
    if (decoded is List) {
      return ImportResult(
        expenses: _parseExpenseList(decoded),
        plans: const [],
        budgets: const [],
      );
    }

    // Envelope v2: root adalah Map
    if (decoded is Map) {
      final map =
          decoded is Map<String, dynamic>
              ? decoded
              : Map<String, dynamic>.from(decoded);

      final expenses =
          map['expenses'] is List
              ? _parseExpenseList(map['expenses'] as List)
              : <Expense>[];
      final plans =
          map['plans'] is List
              ? _parsePlanList(map['plans'] as List)
              : <PlanItem>[];
      final budgets =
          map['budgets'] is List
              ? _parseBudgetList(map['budgets'] as List)
              : <BudgetItem>[];

      return ImportResult(expenses: expenses, plans: plans, budgets: budgets);
    }

    throw const FormatException('Format JSON tidak dikenali');
  }

  static List<Expense> _parseExpenseList(List raw) {
    final expenses = <Expense>[];
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        final map =
            item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from(item);
        var exp = Expense.fromMap(map);
        final parsedDate = _parseDateTime((map['date'] ?? '').toString(), '');
        if (parsedDate == null) continue;
        exp = exp.copyWith(date: parsedDate);
        if (!exp.amount.isFinite || exp.amount <= 0) continue;
        exp = exp.copyWith(amount: exp.amount.roundToDouble());
        if (exp.amount <= 0) continue;
        if (exp.id.trim().isEmpty || exp.id == 'null') {
          exp = exp.copyWith(id: _uuid.v4());
        }
        expenses.add(exp);
      } catch (error) {
        // Lewati item korup agar baris valid tetap dapat diimpor
        AppLogger.debug('IMPORT', 'Item expense dilewati (korup)', error);
      }
    }
    return expenses;
  }

  static List<PlanItem> _parsePlanList(List raw) {
    final plans = <PlanItem>[];
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        final map =
            item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from(item);
        final id = (map['id'] ?? '').toString().trim();
        final title = (map['title'] ?? map['name'] ?? '').toString().trim();
        final rawTarget = _finiteDouble(map['targetAmount']);
        final rawCurrent = _finiteDouble(map['currentAmount'] ?? 0);
        final targetAmount = rawTarget?.roundToDouble();
        final currentAmount = rawCurrent?.roundToDouble();
        if (id.isEmpty ||
            id == 'null' ||
            title.isEmpty ||
            targetAmount == null ||
            targetAmount <= 0 ||
            currentAmount == null ||
            currentAmount < 0) {
          continue;
        }

        final normalized =
            Map<String, dynamic>.from(map)
              ..['id'] = id
              ..['title'] = title
              ..['targetAmount'] = targetAmount
              ..['currentAmount'] = currentAmount;
        plans.add(PlanItem.fromMap(normalized));
      } catch (error) {
        AppLogger.debug('IMPORT', 'Item plan dilewati (korup)', error);
      }
    }
    return plans;
  }

  static List<BudgetItem> _parseBudgetList(List raw) {
    final budgets = <BudgetItem>[];
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        final map =
            item is Map<String, dynamic>
                ? item
                : Map<String, dynamic>.from(item);
        final id = (map['id'] ?? '').toString().trim();
        final category = (map['category'] ?? '').toString().trim();
        final limitAmount = _finiteDouble(map['limitAmount'])?.roundToDouble();
        final threshold = _finiteDouble(
          map['threshold'] ?? map['alertThreshold'] ?? 80.0,
        );
        if (id.isEmpty ||
            id == 'null' ||
            category.isEmpty ||
            limitAmount == null ||
            limitAmount <= 0 ||
            threshold == null ||
            threshold < 50 ||
            threshold > 100) {
          continue;
        }

        final normalized =
            Map<String, dynamic>.from(map)
              ..['id'] = id
              ..['category'] = category
              ..['limitAmount'] = limitAmount
              ..['threshold'] = threshold;
        budgets.add(BudgetItem.fromMap(normalized));
      } catch (error) {
        AppLogger.debug('IMPORT', 'Item budget dilewati (korup)', error);
      }
    }
    return budgets;
  }

  static double? _finiteDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      final parsed = value.toDouble();
      return parsed.isFinite ? parsed : null;
    }
    final parsed = double.tryParse(value.toString().trim());
    return parsed != null && parsed.isFinite ? parsed : null;
  }

  /// Mengurai string CSV transaksi secara toleran terhadap BOM, delimiter `,`/`;`,
  /// urutan header yang berbeda, format angka `1.500,00`, serta baris korup.
  static List<Expense> parseCsvContent(String content) {
    final normalized =
        stripBom(
          content,
        ).replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (normalized.isEmpty) return [];

    final firstNewline = normalized.indexOf('\n');
    final firstLine =
        firstNewline == -1 ? normalized : normalized.substring(0, firstNewline);
    final delimiter = _detectDelimiter(firstLine);

    final rows = CsvToListConverter(
      fieldDelimiter: delimiter,
      eol: '\n',
      shouldParseNumbers: false,
    ).convert(normalized);

    if (rows.isEmpty) return [];

    final colMap = _detectHeaderColumns(rows.first);
    final hasHeader = colMap != null;
    final startRow = hasHeader ? 1 : 0;

    final expenses = <Expense>[];
    for (int i = startRow; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;

      final exp = _parseCsvRow(row, colMap);
      if (exp != null) {
        expenses.add(exp);
      }
    }
    return expenses;
  }

  static String _detectDelimiter(String headerLine) {
    int commas = 0;
    int semicolons = 0;
    bool inQuotes = false;
    for (int i = 0; i < headerLine.length; i++) {
      final ch = headerLine[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
      } else if (!inQuotes) {
        if (ch == ',') commas++;
        if (ch == ';') semicolons++;
      }
    }
    return semicolons > commas ? ';' : ',';
  }

  static Map<String, int>? _detectHeaderColumns(List<dynamic> firstRow) {
    final mapping = <String, int>{};
    for (int idx = 0; idx < firstRow.length; idx++) {
      final key = firstRow[idx].toString().toLowerCase().trim().replaceAll(
        RegExp(r'[\s_\-]'),
        '',
      );
      if (key == 'id') {
        mapping['id'] = idx;
      } else if (const {
        'judul',
        'title',
        'deskripsi',
        'catatan',
        'keterangan',
        'note',
      }.contains(key)) {
        mapping['title'] = idx;
      } else if (const {
        'jumlah',
        'amount',
        'nominal',
        'harga',
        'total',
      }.contains(key)) {
        mapping['amount'] = idx;
      } else if (const {'tanggal', 'date'}.contains(key)) {
        mapping['date'] = idx;
      } else if (const {'kategori', 'category'}.contains(key)) {
        mapping['category'] = idx;
      } else if (const {'waktu', 'time'}.contains(key)) {
        mapping['time'] = idx;
      } else if (const {'tipe', 'type', 'jenis'}.contains(key)) {
        mapping['type'] = idx;
      } else if (const {'planid', 'idtabungan'}.contains(key)) {
        mapping['planId'] = idx;
      }
    }
    // Dianggap header valid bila minimal mengenali kolom jumlah & (tanggal/judul)
    if (mapping.containsKey('amount') &&
        (mapping.containsKey('date') || mapping.containsKey('title'))) {
      return mapping;
    }
    return null;
  }

  static Expense? _parseCsvRow(List<dynamic> row, Map<String, int>? colMap) {
    String cell(String key, int fallbackIdx) {
      final idx = colMap != null ? colMap[key] : fallbackIdx;
      if (idx == null || idx < 0 || idx >= row.length) return '';
      return row[idx].toString().trim();
    }

    final parsedAmount = parseFlexibleAmount(cell('amount', 2));
    if (parsedAmount == null) return null;
    final amount = parsedAmount.roundToDouble();
    if (amount <= 0) return null;

    final date = _parseDateTime(cell('date', 3), cell('time', 5));
    if (date == null) return null;

    final rawId = cell('id', 0);
    final id = rawId.isNotEmpty ? rawId : _uuid.v4();
    final title = cell('title', 1);
    final rawCat = cell('category', 4);
    final category = rawCat.isNotEmpty ? rawCat : 'Lainnya';
    final rawType = cell('type', 6).toLowerCase();
    final type =
        const {'income', 'pemasukan', 'masuk', 'in'}.contains(rawType)
            ? 'income'
            : 'expense';
    final rawPlanId = cell('planId', 7);
    final planId = rawPlanId.isNotEmpty ? rawPlanId : null;

    return Expense(
      id: id,
      title: title,
      amount: amount,
      date: date,
      category: category,
      type: type,
      planId: planId,
    );
  }

  /// Mengurai nominal uang lintas format (`15000`, `1.500,00`, `1,500.50`, `Rp 25.000`).
  /// Mengembalikan `null` jika tidak valid atau <= 0.
  static double? parseFlexibleAmount(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;

    // Hilangkan prefix mata uang & spasi
    s =
        s
            .replaceAll(RegExp(r'\b(?:rp|idr)\b\.?', caseSensitive: false), '')
            .trim();
    s = s.replaceAll(RegExp(r'\s+'), '');
    if (s.isEmpty || s.startsWith('-')) return null;

    final hasComma = s.contains(',');
    final hasDot = s.contains('.');

    if (hasComma && hasDot) {
      final lastComma = s.lastIndexOf(',');
      final lastDot = s.lastIndexOf('.');
      if (lastComma > lastDot) {
        // Format Indonesia/Eropa: 1.500.000,50
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        // Format US: 1,500,000.50
        s = s.replaceAll(',', '');
      }
    } else if (hasComma) {
      final lastComma = s.lastIndexOf(',');
      final after = s.length - lastComma - 1;
      final commaCount = ','.allMatches(s).length;
      if (commaCount == 1 && (after == 1 || after == 2)) {
        s = s.replaceAll(',', '.');
      } else {
        s = s.replaceAll(',', '');
      }
    } else if (hasDot) {
      final lastDot = s.lastIndexOf('.');
      final after = s.length - lastDot - 1;
      final dotCount = '.'.allMatches(s).length;
      if (dotCount > 1 || (after == 3 && !s.startsWith('0.'))) {
        s = s.replaceAll('.', '');
      }
    }

    final val = double.tryParse(s);
    if (val == null || !val.isFinite || val <= 0) return null;
    return val;
  }

  static DateTime? _parseDateTime(String dateRaw, String timeRaw) {
    if (dateRaw.isEmpty) return null;

    final raw = dateRaw.trim();
    DateTime? parsed;

    final isoMatch = RegExp(
      r'^(\d{4})-(\d{1,2})-(\d{1,2})(?:[T ].*)?$',
    ).firstMatch(raw);
    if (isoMatch != null) {
      final year = int.tryParse(isoMatch.group(1)!);
      final month = int.tryParse(isoMatch.group(2)!);
      final day = int.tryParse(isoMatch.group(3)!);
      if (!_isValidCalendarDate(year, month, day)) return null;
      parsed = DateTime.tryParse(raw);
      if (parsed == null ||
          parsed.year != year ||
          parsed.month != month ||
          parsed.day != day) {
        return null;
      }
    } else {
      final dmyMatch = RegExp(
        r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$',
      ).firstMatch(raw);
      if (dmyMatch != null) {
        final day = int.tryParse(dmyMatch.group(1)!);
        final month = int.tryParse(dmyMatch.group(2)!);
        final year = int.tryParse(dmyMatch.group(3)!);
        if (!_isValidCalendarDate(year, month, day)) return null;
        parsed = DateTime(year!, month!, day!);
      } else {
        parsed = DateTime.tryParse(raw);
      }
    }
    if (parsed == null) return null;

    if (timeRaw.isNotEmpty &&
        parsed.hour == 0 &&
        parsed.minute == 0 &&
        parsed.second == 0) {
      final tm = RegExp(
        r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$',
      ).firstMatch(timeRaw);
      if (tm != null) {
        final h = int.tryParse(tm.group(1)!) ?? 0;
        final m = int.tryParse(tm.group(2)!) ?? 0;
        final sec = int.tryParse(tm.group(3) ?? '0') ?? 0;
        if (h >= 0 && h < 24 && m >= 0 && m < 60 && sec >= 0 && sec < 60) {
          parsed = DateTime(parsed.year, parsed.month, parsed.day, h, m, sec);
        }
      }
    }
    return parsed;
  }

  /// Round-trip DateTime menolak tanggal mustahil (31/02, 29/02 non-kabisat)
  /// tanpa menormalkannya diam-diam ke bulan berikutnya.
  static bool _isValidCalendarDate(int? year, int? month, int? day) {
    if (year == null || month == null || day == null) return false;
    if (month < 1 || month > 12 || day < 1 || day > 31) return false;
    final dt = DateTime(year, month, day);
    return dt.year == year && dt.month == month && dt.day == day;
  }
}
