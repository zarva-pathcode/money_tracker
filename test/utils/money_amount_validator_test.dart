import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';

void main() {
  group('MoneyAmountValidator', () {
    test('menerima nominal positif dalam batas aman', () {
      expect(MoneyAmountValidator.validatePositive(1), isNull);
      expect(
        MoneyAmountValidator.validatePositive(
          MoneyAmountValidator.maxAmount,
        ),
        isNull,
      );
      expect(MoneyAmountValidator.validateNonNegative(0), isNull);
    });

    test('menolak nol, negatif, NaN, Infinity, dan di atas batas', () {
      expect(MoneyAmountValidator.validatePositive(0), isNotEmpty);
      expect(MoneyAmountValidator.validatePositive(-1000), isNotEmpty);
      expect(MoneyAmountValidator.validatePositive(double.nan), isNotEmpty);
      expect(
        MoneyAmountValidator.validatePositive(double.infinity),
        isNotEmpty,
      );
      expect(
        MoneyAmountValidator.validatePositive(
          MoneyAmountValidator.maxAmount + 1,
        ),
        MoneyAmountValidator.tooLargeMessage,
      );
      expect(MoneyAmountValidator.validateNonNegative(-1), isNotEmpty);
    });

    test('validasi teks input menolak negatif dan terlalu besar', () {
      expect(
        MoneyAmountValidator.validateDigitsText(
          '1.000.000.000.000',
          requiredPositive: true,
        ),
        MoneyAmountValidator.tooLargeMessage,
      );
      expect(
        MoneyAmountValidator.validateDigitsText(
          '-5000',
          requiredPositive: true,
        ),
        isNotEmpty,
      );
      expect(
        MoneyAmountValidator.validateDigitsText(''),
        isNull,
      );
      expect(
        MoneyAmountValidator.validateDigitsText(
          '0',
          requiredPositive: true,
        ),
        isNotEmpty,
      );
      expect(
        MoneyAmountValidator.validateDigitsText(
          '999.999.999.999',
          requiredPositive: true,
        ),
        isNull,
      );
    });
  });
}
