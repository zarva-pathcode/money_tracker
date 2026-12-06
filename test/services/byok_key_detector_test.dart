import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/byok_config.dart';
import 'package:money_tracker/services/byok_key_detector.dart';

void main() {
  group('ByokKeyDetector', () {
    test('mendeteksi prefix pasti Gemini, OpenRouter, Groq, OpenAI', () {
      final gemini = ByokKeyDetector.detect('AIzaSyDemoGeminiKey123');
      expect(gemini.provider, ByokProviderType.gemini);
      expect(gemini.isAmbiguous, isFalse);

      final openRouterV1 = ByokKeyDetector.detect('sk-or-v1-abc123');
      expect(openRouterV1.provider, ByokProviderType.openrouter);
      expect(openRouterV1.isAmbiguous, isFalse);

      final openRouterLegacy = ByokKeyDetector.detect('sk-or-abc123');
      expect(openRouterLegacy.provider, ByokProviderType.openrouter);
      expect(openRouterLegacy.isAmbiguous, isFalse);

      final groq = ByokKeyDetector.detect('gsk_abc123xyz');
      expect(groq.provider, ByokProviderType.groq);
      expect(groq.isAmbiguous, isFalse);

      final openaiProj = ByokKeyDetector.detect('sk-proj-abc123xyz');
      expect(openaiProj.provider, ByokProviderType.openai);
      expect(openaiProj.isAmbiguous, isFalse);

      final openaiSvc = ByokKeyDetector.detect('sk-svcacct-abc123xyz');
      expect(openaiSvc.provider, ByokProviderType.openai);
      expect(openaiSvc.isAmbiguous, isFalse);
    });

    test('mendeteksi DeepSeek 32-hex sebagai ambigu', () {
      final lower = ByokKeyDetector.detect(
        'sk-0123456789abcdef0123456789abcdef',
      );
      expect(lower.provider, ByokProviderType.deepseek);
      expect(lower.isAmbiguous, isTrue);

      final upper = ByokKeyDetector.detect(
        'sk-0123456789ABCDEF0123456789ABCDEF',
      );
      expect(upper.provider, ByokProviderType.deepseek);
      expect(upper.isAmbiguous, isTrue);
    });

    test('mendeteksi sk- lainnya sebagai OpenAI ambigu', () {
      final shortSk = ByokKeyDetector.detect('sk-abc12345');
      expect(shortSk.provider, ByokProviderType.openai);
      expect(shortSk.isAmbiguous, isTrue);

      final nonHex32 = ByokKeyDetector.detect(
        'sk-0123456789abcdef0123456789abcdez',
      );
      expect(nonHex32.provider, ByokProviderType.openai);
      expect(nonHex32.isAmbiguous, isTrue);
    });

    test('menangani key kosong, spasi berlebih, dan pola asing', () {
      final trimmed = ByokKeyDetector.detect('   AIzaTrimmedKey   ');
      expect(trimmed.provider, ByokProviderType.gemini);
      expect(trimmed.isAmbiguous, isFalse);

      final empty = ByokKeyDetector.detect('   ');
      expect(empty.provider, isNull);
      expect(empty.isAmbiguous, isTrue);

      final unknown = ByokKeyDetector.detect('custom-token-999');
      expect(unknown.provider, isNull);
      expect(unknown.isAmbiguous, isTrue);
    });
  });
}
