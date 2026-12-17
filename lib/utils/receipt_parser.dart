import 'package:flutter/foundation.dart';

class ReceiptParser {
  static const _minPrice = 200;
  static const _maxPrice = 100000000;

  /// Keyword anchor: original → daftar kemungkinan OCR typo
  static final _keywordVariants = <String, List<String>>{
    'TOTAL': ['TOTAL', 'TOTA1', 'TOTAI', 'T0TAL', 'TOTAl'],
    'GRAND TOTAL': ['GRAND TOTAL', 'GRAND T0TAL', 'GRAND TOTA1'],
    'GRAND': ['GRAND', 'GRAND'],
    'TOTAL BAYAR': ['TOTAL BAYAR', 'TOTAL BAYA', 'TOTAL BAYAR', 'T0TAL BAYAR'],
    'TOTAL HARGA': ['TOTAL HARGA', 'TOTAL HARGA', 'T0TAL HARGA'],
    'TOTAL BELANJA': ['TOTAL BELANJA', 'TOTAL BELANJA', 'T0TAL BELANJA'],
    'JUMLAH': ['JUMLAH', 'JUMLAH', 'JUML4H'],
    'BAYAR': ['BAYAR', 'BAYAR', 'B4YAR'],
    'KEMBALI': ['KEMBALI', 'KEMBAL1', 'K3MBALI'],
    'NET TOTAL': ['NET TOTAL', 'NET T0TAL', 'N3T TOTAL'],
    'NETTO': ['NETTO', 'NETT0'],
    'AMOUNT': ['AMOUNT', 'AM0UNT', 'AMOUNT'],
    'CASH': ['CASH', 'CASH', 'CA5H', 'C4511'],
    'TUNAI': ['TUNAI', 'TUNA1', 'TUNAI'],
    'DEBIT': ['DEBIT', 'DEB1T', 'DEB1T', 'DE8IT'],
    'KREDIT': ['KREDIT', 'KRED1T'],
    'QRIS': ['QRIS', 'QR1S'],
    'VISA': ['VISA', 'V1SA', 'VI5A'],
    'CHARGE': ['CHARGE', 'CHARG3', 'CHARGE'],
    'GOPAY': ['GOPAY', 'G0PAY', 'GOP4Y'],
    'OVO': ['OVO', '0V0', 'OVO'],
    'SHOPEEPAY': ['SHOPEEPAY', 'SHOPEEP4Y', 'SPAY'],
    'DANA': ['DANA', 'DAN4', 'DANA'],
    'PEMBAYARAN SEBENARNYA': [
      'PEMBAYARAN SEBENARNYA',
      'PEMBAYARAN',
      'PEMB4YARAN SEBENARNYA',
    ],
    'SUBTOTAL': ['SUBTOTAL', 'SUBT0TAL', 'SUB T0TAL'],
  };

  static final _receiptKeywordSignal = RegExp(
    r'\b(?:total|subtotal|sub\s+total|bayar|tunai|kembali|kembalian|cash|'
    r'qris|qty|tax|ppn|diskon|struk|nota|invoice|merchant|toko|harga|'
    r'jumlah|tagihan|kasir|receipt|pembayaran|belanja)\b',
    caseSensitive: false,
  );
  static final _currencySignal = RegExp(
    r'(?:^|[^a-z])(?:rp|idr)(?:[^a-z]|$)',
    caseSensitive: false,
  );
  static final _structuredPriceSignal = RegExp(
    r'\b\d{1,3}(?:[.,]\d{3})+\b',
  );

  /// Apakah teks OCR lokal punya sinyal wajar sebagai struk.
  ///
  /// Teks kosong, angka tahun halaman, jam, atau nomor pendek tanpa konteks
  /// transaksi ditolak agar MLKit tidak menghasilkan nominal palsu.
  static bool isLikelyReceiptText(String text, {double? total}) {
    if (text.trim().isEmpty || total == null || !total.isFinite || total <= 0) {
      return false;
    }
    final raw = text.trim();
    final lower = raw.toLowerCase();
    return _receiptKeywordSignal.hasMatch(lower) ||
        _currencySignal.hasMatch(lower) ||
        _structuredPriceSignal.hasMatch(raw);
  }

  /// Ekstrak total belanja dari teks OCR mentah
  static double? parseFromRawText(String text) {
    if (text.isEmpty) return null;
    final lines =
        text
            .split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
    if (lines.isEmpty) return null;

    return _extractTotal(lines);
  }

  static double? _extractTotal(List<String> rawLines) {
    final normalized = rawLines.map(_normalizeLine).toList();

    // --- Priority search: keyword anchoring ---
    // Level 1: Total belanja bersih (paling akurat, tidak sekadar uang tunai)
    // Level 2: Pembayaran digital / total umum
    // Level 3: Tunai fisik (CASH/TUNAI) — hanya digunakan sebagai fallback terakhir
    final priorities = [
      [
        'GRAND TOTAL',
        'TOTAL BAYAR',
        'PEMBAYARAN SEBENARNYA',
        'TOTAL TAGIHAN',
        'TOTAL BELANJA',
        'NET TOTAL',
        'NETTO',
        'TOTAL AKHIR',
      ],
      [
        'TOTAL HARGA',
        'TOTAL',
        'JUMLAH',
        'AMOUNT',
        'QRIS',
        'DEBIT',
        'KREDIT',
        'GOPAY',
        'OVO',
        'SHOPEEPAY',
        'DANA',
        'VISA',
        'CHARGE',
      ],
      ['CASH', 'TUNAI', 'BAYAR'],
    ];

    for (final group in priorities) {
      for (int i = 0; i < normalized.length; i++) {
        final line = normalized[i];

        final hasKeyword = group.any((kw) => _fuzzyContains(line, kw));
        if (!hasKeyword) continue;
        if (_fuzzyContains(line, 'SUBTOTAL') ||
            _fuzzyContains(line, 'SUB TOTAL')) {
          continue;
        }

        // Cek baris ini, lalu max 5 baris ke bawah (expand window)
        for (int j = 0; j <= 5 && i + j < normalized.length; j++) {
          final target = normalized[i + j];
          if (target.isEmpty) continue;
          final prices = _extractPrices(target);
          if (prices.isNotEmpty) {
            // Special case: jika keyword adalah CASH/TUNAI/BAYAR, jangan langsung
            // kembalikan harga pertama. Scan 7 baris ke bawah dan cari total belanja
            // dengan logika Cash - Change = Total.
            if (group.first == 'CASH') {
              final smartTotal = _resolveCashChange(normalized, i, j);
              if (smartTotal != null) {
                debugPrint("ReceiptParser: smart CASH resolved -> $smartTotal");
                return smartTotal;
              }
              // Jika gagal menemukan relasi matematika di sekitar kata CASH,
              // DILARANG mengambil angka pertama (karena sering jebol ke harga barang).
              // Lanjutkan loop agar jatuh ke metode Fallback Bottom-40%.
              continue;
            }
            prices.sort((a, b) => b.compareTo(a));
            debugPrint(
              "ReceiptParser: matched '${target.trim()}' -> ${prices.first}",
            );
            return prices.first;
          }
        }
      }
    }

    // --- Fallback: bottom 40% ambil nominal terbesar ---
    final startIdx = (normalized.length * 0.6).floor();
    final bottom = normalized.sublist(startIdx);
    final allPrices = <double>[];
    for (final line in bottom) {
      allPrices.addAll(_extractPrices(line));
    }

    // Filter angka negatif (diskon/pembulatan dibuang dari kandidat utama)
    final positiveBottomPrices = allPrices.where((p) => p > 0).toSet().toList();

    // Coba temukan hubungan Cash - Kembali = Total
    if (positiveBottomPrices.isNotEmpty) {
      positiveBottomPrices.sort((a, b) => b.compareTo(a));
      // Hanya lihat 5-10 angka terbesar yang potensial
      final topPrices = positiveBottomPrices.take(10).toList();

      for (int i = 0; i < topPrices.length; i++) {
        for (int j = i + 1; j < topPrices.length; j++) {
          double maxVal = topPrices[i]; // Diduga Uang Tunai (e.g. 150.000)
          double midVal = topPrices[j]; // Diduga Total Belanja (e.g. 120.800)

          if (maxVal <= midVal) continue;
          double diff = maxVal - midVal;

          // Cari kembalian yang merupakan angka ketiga yang beda
          bool hasChangeMatch = topPrices.any(
            (val) =>
                val != maxVal && val != midVal && (val - diff).abs() <= 1000,
          );

          if (hasChangeMatch && midVal > _minPrice) {
            debugPrint(
              "ReceiptParser: math relation found! Cash: $maxVal, Total: $midVal",
            );
            return midVal;
          }
        }
      }

      debugPrint(
        "ReceiptParser: fallback bottom -> ${positiveBottomPrices.first}",
      );
      return positiveBottomPrices.first;
    }

    // --- Last resort: seluruh dokumen, ambil nominal terbesar ---
    final allDocPrices = <double>[];
    for (final line in normalized) {
      allDocPrices.addAll(_extractPrices(line));
    }
    if (allDocPrices.isNotEmpty) {
      allDocPrices.sort((a, b) => b.compareTo(a));
      debugPrint("ReceiptParser: last resort -> ${allDocPrices.first}");
      return allDocPrices.first;
    }

    debugPrint("ReceiptParser: GAGAL");
    return null;
  }

  /// Cerdas membedakan Uang Tunai vs Total Belanja
  static double? _resolveCashChange(
    List<String> normalized,
    int startLine,
    int currentJ,
  ) {
    // Kumpulkan seluruh angka di 5-7 baris ke bawah setelah keyword CASH ditemukan
    final prices = <double>[];
    for (int k = 0; k <= 7 && startLine + k < normalized.length; k++) {
      prices.addAll(_extractPrices(normalized[startLine + k]));
    }

    // Filter angka negatif (diskon/pembulatan tidak dihitung sebagai kandidat pembayaran utama)
    final positivePrices = prices.where((p) => p > 0).toSet().toList();

    if (positivePrices.length >= 2) {
      positivePrices.sort((a, b) => b.compareTo(a));
      // Cari hubungan Tunai - Kembali = Total Belanja
      // Membutuhkan 3 angka berbeda: Tunai (cash), Total (total), dan Kembalian (change)
      for (int m = 0; m < positivePrices.length; m++) {
        for (int n = m + 1; n < positivePrices.length; n++) {
          double cash = positivePrices[m];
          double total = positivePrices[n];

          // Tunai harus lebih besar dari Total Belanja
          if (cash <= total) continue;

          double diff = cash - total;

          // Periksa apakah angka selisih ini benar-benar muncul sebagai angka *berbeda* di list (bukan dirinya sendiri)
          bool hasChangeMatch = positivePrices.any(
            (val) => val != cash && val != total && (val - diff).abs() <= 1000,
          );

          if (hasChangeMatch && total > _minPrice) {
            return total;
          }
        }
      }
    }
    return null; // Gagal memvalidasi logik kasir
  }

  static bool _fuzzyContains(String text, String keyword) {
    final variants = _keywordVariants[keyword] ?? [keyword];
    return variants.any((v) => text.contains(v));
  }

  // ==========================================
  // Normalisasi
  // ==========================================
  static String _normalizeLine(String line) {
    String s = line.toUpperCase().trim();

    // Koreksi OCR typo context-aware: O→0, I→1, B→8 HANYA jika diapit digit
    // (mis. "0R15.000" → "0R15.000" ok, "INDOMARET" → tetap "INDOMARET")
    s = s.replaceAllMapped(RegExp(r'(?<=\d)[OQ](?=\d)'), (m) => '0');
    s = s.replaceAllMapped(RegExp(r'(?<=\d)[Il](?=\d)'), (m) => '1');
    s = s.replaceAllMapped(RegExp(r'(?<=\d)[B](?=\d)'), (m) => '8');

    // Bersihkan prefix RP/IDR
    s = s.replaceAll(RegExp(r'\b(?:RP|IDR)\.?\s*'), '');

    return s;
  }

  // ==========================================
  // Ekstraksi harga dari satu baris
  // ==========================================
  static List<double> _extractPrices(String line) {
    final result = <double>[];

    // Jangan proses baris yang kelihatannya berisi kuantitas barang
    if (RegExp(r'\d+\s*[xX]\s*\d+').hasMatch(line)) return result;
    if (line.toUpperCase().contains('PCS')) return result;
    if (line.contains('@')) return result;

    // Pattern: ribuan.detik → ribuan,detik → integer (prioritas tinggi ke rendah)
    // Menggunakan word character boundaries (\b) untuk mencegah pemotongan
    final pricePattern = RegExp(
      r'\b\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?\b|\b\d+\b',
    );
    final matches = pricePattern.allMatches(line);

    for (final m in matches) {
      final raw = m.group(0)!;

      // Exclude: barcode >13 digit, timestamp (mengandung ':'), quantity <3 digit
      if (raw.length > 13) continue;
      if (raw.contains(':')) continue;
      if (raw.length < 3) continue;

      final parsed = _parsePrice(raw);
      if (parsed != null && _isValidPrice(parsed, line, raw)) {
        result.add(parsed);
      }
    }

    // Debug: log semua harga yang ditemukan per baris
    if (result.isNotEmpty) {
      debugPrint("ReceiptParser _extractPrices('$line') -> $result");
    }

    return result;
  }

  static double? _parsePrice(String raw) {
    String s = raw;

    // Buang separator di ujung
    s = s.replaceAll(RegExp(r'^[.,]+|[.,]+$'), '');

    final lastDot = s.lastIndexOf('.');
    final lastComma = s.lastIndexOf(',');

    int lastSepIndex = lastDot > lastComma ? lastDot : lastComma;

    if (lastSepIndex != -1) {
      // Hitung ada berapa karakter setelah pemisah terakhir
      int charsAfterSep = s.length - lastSepIndex - 1;

      if (charsAfterSep == 1 || charsAfterSep == 2) {
        // Ini adalah desimal (mis. ,50 atau .00)
        // Hapus semua pemisah ribuan di depan, jadikan pemisah akhir sebagai '.'
        String intPart = s
            .substring(0, lastSepIndex)
            .replaceAll(RegExp(r'[.,]'), '');
        String decPart = s.substring(lastSepIndex + 1);
        s = '$intPart.$decPart';
      } else {
        // charsAfterSep == 3 (mis. .000 atau ,500)
        // Berarti ini pemisah ribuan. Buang semua titik/koma.
        s = s.replaceAll(RegExp(r'[.,]'), '');
      }
    } else {
      // Tidak ada separator → angka bulat
      s = s.replaceAll(RegExp(r'[.,]'), '');
    }

    return double.tryParse(s);
  }

  static final _dateLabel = RegExp(r'\b(?:TGL|TANGGAL|DATE|JAM|WAKTU|TIME)\b');
  static final _datePattern = RegExp(
    r'\b\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}\b|'
    r'\b\d{4}[/\-.]\d{1,2}[/\-.]\d{1,2}\b',
  );
  static final _monthName = RegExp(
    r'\b(?:JAN|FEB|MAR|APR|MEI|MAY|JUN|JUL|AGU|AUG|SEP|OKT|OCT|NOV|DES|DEC)\b',
  );
  static final _totalContext = RegExp(
    r'\b(?:TOTAL|GRAND|SUBTOTAL|SUB TOTAL|TUNAI|BAYAR|CASH|AMOUNT|JUMLAH|NETTO)\b',
  );

  static bool _isDateContext(String line) {
    return _dateLabel.hasMatch(line) ||
        _datePattern.hasMatch(line) ||
        _monthName.hasMatch(line);
  }

  static bool _isValidPrice(double value, String line, String raw) {
    if (value >= 1900 && value <= 2099) {
      final hasGrouping = raw.contains('.') || raw.contains(',');
      final isTotalLine = _totalContext.hasMatch(line);
      if (!hasGrouping && !isTotalLine && _isDateContext(line)) {
        return false;
      }
    }
    if (value < _minPrice || value > _maxPrice) {
      return false;
    }
    return true;
  }
}
