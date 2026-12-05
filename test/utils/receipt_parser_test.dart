import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/receipt_parser.dart';

void main() {
  group('ReceiptParser total 1900..2099', () {
    test('TOTAL Rp 2.000 dianggap nominal, bukan tahun', () {
      const text = '''
WARUNG MAKAN
Tgl: 05/12/2026
TOTAL Rp 2.000
''';
      expect(ReceiptParser.parseFromRawText(text), 2000);
    });

    test('TOTAL 2.000 tanpa prefix Rp tetap nominal', () {
      const text = '''
TOKO SEMBAKO
Tgl: 05/12/2026
TOTAL 2.000
''';
      expect(ReceiptParser.parseFromRawText(text), 2000);
    });

    test('tahun pada tanggal diabaikan, total lain tetap terbaca', () {
      const text = '''
Tgl: 05/12/2026
TOTAL 15.000
''';
      expect(ReceiptParser.parseFromRawText(text), 15000);
    });

    test('item 2.000 valid saat tanggal berformat ISO', () {
      const text = '''
Tgl: 2026-12-05
Item 2.000
TOTAL 2.000
''';
      expect(ReceiptParser.parseFromRawText(text), 2000);
    });

    test('tahun bulan-teks tidak menutupi total ribuan', () {
      const text = '''
Tanggal 05 Des 2026
TOTAL 2.000
''';
      expect(ReceiptParser.parseFromRawText(text), 2000);
    });
  });
}
