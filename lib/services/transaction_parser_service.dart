import 'package:flutter/foundation.dart';
import '../services/dictionary_service.dart';
import '../services/amount_parser_service.dart';
import '../services/text_parser_service.dart';
import '../utils/constants.dart' as constants;
import '../utils/money_amount_validator.dart';

class ParsedTransaction {
  final String type;
  final String description;
  final int amount;
  final String category;
  final String? intent;

  ParsedTransaction({
    required this.type,
    required this.description,
    required this.amount,
    this.category = 'Lainnya',
    this.intent,
  });

  Map<String, dynamic> toMap() => {
    'type': type,
    'description': description,
    'amount': amount,
    'category': category,
  };

  @override
  String toString() =>
      'ParsedTransaction(type: $type, description: $description, '
      'amount: $amount, category: $category)';
}

class TransactionParserService {
  TransactionParserService._();

  static final DictionaryService _dict = DictionaryService.instance;

  // ---- Static compiled regex ----
  static final _whitespace = RegExp(r'\s+');
  static final _sepStart = RegExp(r'^(dan\s|,\s*)+');
  static final _sepEnd = RegExp(r'(dan\s|,\s*)+$');
  static final _trailingPunct = RegExp(r'[.,;]+$');
  static final _leadingPunct = RegExp(r'^[.,;:!?]+');
  static final _rpPattern = RegExp(r'\brp\b', caseSensitive: false);
  static final _currencyContextPattern = RegExp(
    r'(?:^|[^a-z])(?:rp|idr)(?:[^a-z]|$)',
    caseSensitive: false,
  );

  /// Panduan ramah saat ucapan tidak dikenali sebagai transaksi.
  static const String notTransactionGuidance =
      'Ucapan tidak dikenali sebagai transaksi. Coba ucapkan seperti: '
      "'beli makan siang 25 ribu' atau 'gaji 5 juta'.";

  /// Kata kunci konteks transaksi yang cukup untuk angka polos tanpa satuan.
  static const Set<String> _transactionContextWords = {
    'beli',
    'beliin',
    'belikan',
    'belanja',
    'bayar',
    'bayarin',
    'makan',
    'makanan',
    'minum',
    'minuman',
    'kopi',
    'jajan',
    'jajanan',
    'bensin',
    'parkir',
    'ongkir',
    'gaji',
    'gajian',
    'terima',
    'dapat',
    'dapet',
    'transfer',
    'masuk',
    'keluar',
    'nabung',
    'menabung',
    'tabung',
    'tabungan',
    'topup',
    'isi',
    'bonus',
    'thr',
    'honor',
    'upah',
    'cair',
    'kirim',
    'dikirim',
    'langganan',
    'tagihan',
    'listrik',
    'internet',
    'pulsa',
    'sewa',
    'kos',
    'obat',
    'dokter',
    'apotek',
    'servis',
    'bengkel',
    'tol',
    'tiket',
    'nonton',
    'hiburan',
    'baju',
    'sepatu',
    'sembako',
    'sayur',
    'buah',
    'daging',
    'telur',
    'roti',
    'nasi',
    'mie',
    'ayam',
    'sate',
    'bakso',
    'warung',
    'resto',
    'kafe',
    'indomaret',
    'alfamart',
    'alfamidi',
    'superindo',
    'grab',
    'gojek',
    'ojol',
    'ojek',
    'taksi',
    'bus',
    'kereta',
    'pesawat',
    'kapal',
    'spp',
    'sekolah',
    'kuliah',
    'sedekah',
    'zakat',
    'donasi',
    'investasi',
    'saham',
    'deposito',
    'emas',
  };

  /// Filler percakapan yang sering bocor di awal/akhir ucapan di ruang ramai.
  /// Hanya dibersihkan sebagai kata utuh di tepi teks agar nama merchant,
  /// nominal, dan satuan (`ribu`, `juta`, `rb`, `jt`) tidak ikut terpotong.
  static const Set<String> _conversationFillers = {
    'eh',
    'em',
    'emm',
    'ehm',
    'ehh',
    'anu',
    'coba',
    'tolong',
    'catat',
    'catatkan',
    'mohon',
    'mas',
    'mbak',
    'kak',
    'kakak',
    'bang',
    'ya',
    'dong',
    'deh',
    'sih',
    'nih',
    'tuh',
    'lho',
    'loh',
  };

  static const List<String> _protectedMealPhrases = [
    'makan siang',
    'makan malam',
    'makan pagi',
  ];

  /// Parse teks STT menjadi list transaksi.
  ///
  /// Flow single-pass:
  /// 1. findAllMonetarySpans — scan sekali untuk semua anchor
  /// 2. Setiap span → 1 klausa (dibatasi oleh posisi span)
  /// 3. Langsung ekstrak amount + intent + deskripsi
  /// 4. Merge same-category
  static List<ParsedTransaction> parse(String input) {
    if (input.trim().isEmpty) return [];

    debugPrint('[STT Input] $input');

    final text = input.toLowerCase().trim();
    final spans = AmountParserService.findAllMonetarySpans(text);
    if (spans.isEmpty) return [];

    final hasContext = _hasTransactionContext(text);
    if (!hasContext &&
        !spans.any((span) => _hasExplicitMoneySignal(span, text))) {
      return [];
    }

    final results = <ParsedTransaction>[];
    int prevEnd = 0;

    for (final span in spans) {
      if (span.start < prevEnd) continue;

      // Amount
      final amount = AmountParserService.tryParseRaw(
        span.rawText,
        span.monetarySuffix,
      );
      if (amount == null || amount <= 0) continue;
      if (!AmountParserService.isMonetary(span, text, amount)) continue;
      if (MoneyAmountValidator.validatePositive(amount.toDouble()) != null) {
        continue;
      }
      if (!hasContext && !_hasExplicitMoneySignal(span, text)) continue;

      // Klausa = text dari prevEnd sampai akhir span
      final clauseText = text.substring(prevEnd, span.end).trim();
      if (clauseText.isEmpty) continue;

      // Sisa teks = clause tanpa fullMatch amount
      final remaining = _buildRawDescription(text, prevEnd, span);

      // Intent
      final intent = _dict.matchIntent(clauseText);

      // Deskripsi bersih
      final description = _buildDescription(remaining, intent);

      // Type
      final type = _determineType(clauseText, intent);

      // Kategori
      final category = _inferCategory(description, type, intent: intent);

      results.add(
        ParsedTransaction(
          type: type,
          description: description,
          amount: amount,
          category: category,
          intent: intent,
        ),
      );

      prevEnd = span.end;
    }

    final merged = _mergeSameCategory(results);
    debugPrint(
      '[STT Result] ${merged.map((r) => "${r.description}=Rp${r.amount} (${r.category})")}',
    );

    return merged;
  }

  static bool _hasTransactionContext(String text) {
    final tokens = text
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .split(' ')
        .where((token) => token.isNotEmpty);
    for (final token in tokens) {
      if (_transactionContextWords.contains(token)) return true;
    }
    if (_dict.matchIntent(text) != null) return true;
    if (_dict.containsIncomeKeyword(text)) return true;
    return _dict.inferCategory(text, 'expense') != 'Lainnya';
  }

  static bool _hasExplicitMoneySignal(MonetarySpan span, String text) {
    if (span.monetarySuffix != null) return true;
    if (_currencyContextPattern.hasMatch(text)) return true;
    if (text.contains('rupiah')) return true;
    return RegExp(
      r'^(?:seceng|noceng|goceng|ceban|noban|goban|cepek|gopek)$',
    ).hasMatch(span.rawText);
  }

  /// Ambil teks mentah dari clause tanpa fullMatch amount.
  static String _buildRawDescription(
    String text,
    int prevEnd,
    MonetarySpan span,
  ) {
    return text.substring(prevEnd, span.start).trim();
  }

  /// Bangun deskripsi bersih: hapus intent + filler + stopwords + cleanup.
  static String _buildDescription(String raw, String? intent) {
    var desc = raw;

    // Hapus intent
    if (intent != null) {
      final idx = desc.toLowerCase().indexOf(intent);
      if (idx >= 0) {
        desc = desc.substring(0, idx) + desc.substring(idx + intent.length);
      }
    }

    // Buang filler percakapan di tepi sebelum stopwords.
    desc = _stripConversationNoise(desc);

    // Hapus stopwords, tetapi pertahankan frasa bermakna seperti "makan siang".
    desc = _removeStopwordsPreservingMealPhrases(desc);
    desc = _stripConversationNoise(desc);

    // Cleanup gabungan (3 pass instead of 6)
    desc = desc.replaceAll(_whitespace, ' ').trim();
    desc = desc.replaceAll(_sepStart, '');
    desc = desc.replaceAll(_sepEnd, '');
    desc = desc.replaceAll(_leadingPunct, '');
    desc = desc.replaceAll(_trailingPunct, '');
    desc = desc.replaceAll(_rpPattern, '');
    desc = desc.replaceAll(_whitespace, ' ').trim();

    return _capitalizeFirst(desc);
  }

  static final _edgePunct = RegExp(r'^[.,;:!?]+|[.,;:!?]+$');

  static String _cleanNoiseWord(String token) {
    return token.replaceAll(_edgePunct, '').toLowerCase();
  }

  static String _stripConversationNoise(String text) {
    final words =
        text
            .trim()
            .split(_whitespace)
            .where((word) => word.isNotEmpty)
            .toList();
    bool isNoise(String word) {
      return _conversationFillers.contains(_cleanNoiseWord(word));
    }

    while (words.isNotEmpty && isNoise(words.first)) {
      words.removeAt(0);
    }
    while (words.isNotEmpty && isNoise(words.last)) {
      words.removeLast();
    }
    return words.join(' ');
  }

  static String _removeStopwordsPreservingMealPhrases(String text) {
    var protectedText = text;
    final restored = <String, String>{};
    for (var i = 0; i < _protectedMealPhrases.length; i++) {
      final phrase = _protectedMealPhrases[i];
      final token = 'zzmeal$i';
      if (protectedText.contains(phrase)) {
        protectedText = protectedText.replaceAll(phrase, token);
        restored[token] = phrase;
      }
    }

    var result = TextParserService.removeStopwords(protectedText);
    for (final entry in restored.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result;
  }

  /// Tentukan type transaksi (income/expense).
  static String _determineType(String text, String? intent) {
    if (intent != null && _dict.isIncomeIntent(intent)) return 'income';
    if (intent == null && _isIncomeText(text)) return 'income';
    if (_dict.containsIncomeKeyword(text)) return 'income';
    return 'expense';
  }

  static bool _isIncomeText(String text) {
    return RegExp(
      r'^(?:gaji|bonus|honor|upah|cair|dikasih|diberi|thr)\b',
    ).hasMatch(text.toLowerCase());
  }

  /// Infer kategori berdasarkan deskripsi.
  static String _inferCategory(
    String description,
    String type, {
    String? intent,
  }) {
    if (type == 'income' && intent != null) {
      if (intent == 'gajian' || intent == 'tf masuk') return 'Gaji';
      if (intent == 'bonus' || intent == 'thr') return 'Bonus';
    }

    if (description.isEmpty) return 'Lainnya';

    final cat = _dict.inferCategory(description, type);
    if (type == 'expense' &&
        constants.Constants.expenseCategories.contains(cat)) {
      return cat;
    }
    if (type == 'income' &&
        constants.Constants.incomeCategories.contains(cat)) {
      return cat;
    }

    return 'Lainnya';
  }

  /// Merge klausa dengan kategori dan type yang sama.
  static List<ParsedTransaction> _mergeSameCategory(
    List<ParsedTransaction> list,
  ) {
    if (list.length <= 1) return list;

    final merged = <ParsedTransaction>[];
    ParsedTransaction? current;

    for (final item in list) {
      if (current == null) {
        current = item;
      } else if (current.type == item.type &&
          current.category == item.category &&
          current.amount > 0 &&
          item.amount > 0) {
        current = ParsedTransaction(
          type: current.type,
          description: '${current.description}, ${item.description}',
          amount: current.amount + item.amount,
          category: current.category,
          intent: current.intent ?? item.intent,
        );
      } else {
        merged.add(current);
        current = item;
      }
    }

    if (current != null) merged.add(current);
    return merged;
  }

  static String _capitalizeFirst(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
