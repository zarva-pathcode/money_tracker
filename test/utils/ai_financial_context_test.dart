import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/utils/ai_financial_context.dart';

void main() {
  group('buildAiFinancialContext', () {
    test(
      'mengambil maksimal 5 kategori teratas dan menyaring nilai invalid',
      () {
        final context = buildAiFinancialContext(
          periodStartDay: 25,
          availableCash: 4850000,
          periodIncome: 6500000,
          periodExpense: 1650000,
          categoryTotals: <String, double>{
            'Makanan': 520000,
            'Transportasi': 210000,
            'Belanja': 180000,
            'Tagihan': 150000,
            'Hiburan': 90000,
            'Lainnya': 30000,
            'NaN': double.nan,
            'Negatif': -10,
          },
        );

        expect(context['periodStartDay'], 25);
        expect(context['availableCash'], 4850000);
        expect(context['periodIncome'], 6500000);
        expect(context['periodExpense'], 1650000);
        expect(context['periodLabel'], isNotEmpty);

        final top = context['topCategories'] as List;
        expect(top, hasLength(5));
        expect(top.map((entry) => entry['category']), [
          'Makanan',
          'Transportasi',
          'Belanja',
          'Tagihan',
          'Hiburan',
        ]);
        expect(top.first['amount'], 520000);
      },
    );

    test('payload request tetap jauh di bawah 100 KiB', () {
      final categories = <String, double>{
        for (var index = 0; index < 500; index++)
          'Kategori $index': (index + 1) * 1000,
      };
      final context = buildAiFinancialContext(
        periodStartDay: 25,
        availableCash: 4850000,
        periodIncome: 6500000,
        periodExpense: 1650000,
        categoryTotals: categories,
      );
      final longMessage = List<String>.filled(1000, 'x').join();
      final payload =
          AiChatRequest(
            message: longMessage,
            history: [
              for (var index = 0; index < 10; index++)
                AiChatMessage(
                  role: index.isEven ? 'user' : 'model',
                  text: longMessage,
                ),
            ],
            financialContext: context,
          ).toJson();

      final bytes = utf8.encode(jsonEncode(payload)).length;
      expect(bytes, lessThan(100 * 1024));
    });
  });
}
