import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/utils/deep_link_router.dart';

void main() {
  group('DeepLinkRouter.parse', () {
    test('host add membuka tambah transaksi', () {
      final action = DeepLinkRouter.parse(Uri.parse('expenseTracker://add'));

      expect(action.type, DeepLinkActionType.addTransaction);
      expect(action.category, isNull);
    });

    test('host voice memulai rekaman suara', () {
      final action = DeepLinkRouter.parse(Uri.parse('expenseTracker://voice'));

      expect(action.type, DeepLinkActionType.startVoice);
    });

    test('add dengan voice=true memulai rekaman suara', () {
      final action = DeepLinkRouter.parse(
        Uri.parse('expenseTracker://add?voice=true'),
      );

      expect(action.type, DeepLinkActionType.startVoice);
    });

    test('kategori pada host add diteruskan', () {
      final action = DeepLinkRouter.parse(
        Uri.parse('expenseTracker://add?category=Transportasi'),
      );

      expect(action.type, DeepLinkActionType.addTransaction);
      expect(action.category, 'Transportasi');
    });

    test('host tidak dikenal fallback ke Home', () {
      final action = DeepLinkRouter.parse(
        Uri.parse('expenseTracker://page?target=stats'),
      );

      expect(action.type, DeepLinkActionType.home);
    });

    test('skema tidak dikenal fallback ke Home', () {
      final action = DeepLinkRouter.parse(Uri.parse('https://add'));

      expect(action.type, DeepLinkActionType.home);
    });

    test('URI null fallback ke Home', () {
      expect(DeepLinkRouter.parse(null).type, DeepLinkActionType.home);
    });
  });
}
