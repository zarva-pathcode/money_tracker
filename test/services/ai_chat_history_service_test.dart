import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/ai_chat_session.dart';
import 'package:money_tracker/services/ai_chat_history_service.dart';
import 'package:money_tracker/services/hive_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('ai_history_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  AiChatSession makeSession(int index, DateTime updatedAt) {
    return AiChatSession(
      id: 'sess_$index',
      title: 'Percakapan $index',
      createdAt: updatedAt.subtract(const Duration(minutes: 5)),
      updatedAt: updatedAt,
      messages: [
        AiChatMessage(role: 'user', text: 'Pertanyaan $index'),
        AiChatMessage(
          role: 'model',
          text: 'Jawaban $index',
          insightCard: const AiInsightCard(
            title: 'Ringkasan',
            deltaLabel: '+10%',
            value: 'Rp 100.000',
            subvalue: 'Rata-rata',
            rows: [
              AiInsightRow(
                label: 'Makanan',
                value: 'Rp 100.000',
                tone: AiInsightTone.negative,
              ),
            ],
          ),
          suggestedActions: const [
            AiSuggestedAction(
              id: 'copy',
              label: 'Salin',
              type: AiSuggestedActionType.copy,
            ),
          ],
          meta: const AiResponseMeta(
            modeUsed: AiChatMode.thinking,
            providerUsed: 'openrouter',
            isFallback: true,
            isByok: true,
          ),
        ),
      ],
    );
  }

  group('AiChatSession.buildTitle', () {
    test('merapikan spasi, mempertahankan <=40 char, dan memotong >40 char', () {
      expect(AiChatSession.buildTitle('   '), 'Percakapan Baru');
      expect(
        AiChatSession.buildTitle('  Kenapa   minggu\nini   naik? '),
        'Kenapa minggu ini naik?',
      );
      final longTitle = AiChatSession.buildTitle(
        'Bagaimana cara mengatur pengeluaran makan dan transportasi bulan ini supaya hemat',
      );
      expect(longTitle.endsWith('...'), isTrue);
      expect(longTitle.length, lessThanOrEqualTo(43));
    });
  });

  group('AiChatHistoryService (Hive)', () {
    test('save dan load memulihkan insightCard, suggestedActions, dan meta', () async {
      final service = AiChatHistoryService();
      final t1 = DateTime(2026, 12, 6, 10, 0);
      final t2 = DateTime(2026, 12, 6, 11, 0);

      await service.saveSession(makeSession(1, t1));
      await service.saveSession(makeSession(2, t2));

      final loaded = await service.loadSessions();
      expect(loaded, hasLength(2));
      expect(loaded.first.id, 'sess_2');
      expect(loaded.last.id, 'sess_1');

      final modelMsg = loaded.first.messages.last;
      expect(modelMsg.insightCard?.value, 'Rp 100.000');
      expect(modelMsg.insightCard?.rows.single.tone, AiInsightTone.negative);
      expect(modelMsg.suggestedActions.single.type, AiSuggestedActionType.copy);
      expect(modelMsg.meta?.modeUsed, AiChatMode.thinking);
      expect(modelMsg.meta?.isByok, isTrue);
      expect(modelMsg.meta?.isFallback, isTrue);
    });

    test('otomatis memangkas sesi terlama saat melebihi 30 sesi', () async {
      final service = AiChatHistoryService();
      final base = DateTime(2026, 11, 1, 8, 0);

      for (var i = 1; i <= 35; i++) {
        await service.saveSession(
          makeSession(i, base.add(Duration(hours: i))),
        );
      }

      final loaded = await service.loadSessions();
      expect(loaded, hasLength(AiChatHistoryService.maxSessions));
      expect(loaded.first.id, 'sess_35');
      expect(loaded.last.id, 'sess_6');
      expect(loaded.any((s) => s.id == 'sess_1'), isFalse);
      expect(loaded.any((s) => s.id == 'sess_5'), isFalse);
    });

    test('chaos: entri Hive korup dilewati aman tanpa crash', () async {
      final service = AiChatHistoryService();
      await service.saveSession(makeSession(1, DateTime(2026, 12, 6, 12, 0)));

      final box = await Hive.openBox<dynamic>(HiveService.aiChatSessionsBoxName);
      await box.put('corrupt_string', 'bukan json atau map');
      await box.put('corrupt_int', 12345);
      await box.put('corrupt_map', <String, dynamic>{
        'id': 'bad_1',
        'createdAt': 'invalid-date',
        'messages': 'not-a-list',
      });

      final loaded = await service.loadSessions();
      expect(loaded, hasLength(1));
      expect(loaded.single.id, 'sess_1');
    });

    test('deleteSession dan clearAll menghapus data di Hive', () async {
      final service = AiChatHistoryService();
      await service.saveSession(makeSession(1, DateTime(2026, 12, 6, 10, 0)));
      await service.saveSession(makeSession(2, DateTime(2026, 12, 6, 11, 0)));

      await service.deleteSession('sess_1');
      var loaded = await service.loadSessions();
      expect(loaded.map((s) => s.id), ['sess_2']);

      await service.clearAll();
      loaded = await service.loadSessions();
      expect(loaded, isEmpty);
    });
  });
}
