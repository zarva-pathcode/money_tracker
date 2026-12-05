import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/rupiah_input_formatter.dart';
import 'package:money_tracker/utils/rupiah_input_parser.dart';

void main() {
  group('RupiahInputParser.parse', () {
    test('format ribuan Indonesia tidak dipotong menjadi desimal', () {
      expect(RupiahInputParser.parse('12.500'), 12500);
      expect(RupiahInputParser.parse('1.250.000'), 1250000);
      expect(RupiahInputParser.parse('Rp 2.000'), 2000);
    });

    test('nominal digit polos tetap terbaca', () {
      expect(RupiahInputParser.parse('25000'), 25000);
      expect(RupiahInputParser.parse(' 1.500 '), 1500);
    });

    test('input kosong atau tanpa digit ditolak aman', () {
      expect(RupiahInputParser.parse(''), isNull);
      expect(RupiahInputParser.parse('   '), isNull);
      expect(RupiahInputParser.parse('huruf acak'), isNull);
      expect(RupiahInputParser.parse('Rp'), isNull);
    });

    test('nominal negatif ditolak', () {
      expect(RupiahInputParser.parse('-12.500'), isNull);
    });
  });

  group('RupiahInputFormatter', () {
    test('menyisipkan pemisah ribuan Indonesia saat mengetik', () {
      const formatter = RupiahInputFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '12500'),
      );
      expect(result.text, '12.500');
    });

    test('mempertahankan format ribuan yang sudah benar', () {
      const formatter = RupiahInputFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '1.250.000'),
      );
      expect(result.text, '1.250.000');
    });
  });
}
