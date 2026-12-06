import 'dart:convert';

import 'package:hive/hive.dart';

import '../models/ai_chat_session.dart';
import '../utils/app_logger.dart';
import 'hive_service.dart';

/// Abstraksi store riwayat sesi chat AI agar mudah diuji & dimock.
abstract interface class AiChatSessionStore {
  Future<Map<String, dynamic>> readAll();
  Future<void> put(String id, Map<String, dynamic> data);
  Future<void> delete(String id);
  Future<void> deleteAll(Iterable<String> ids);
  Future<void> clear();
}

/// Implementasi store Hive pada box khusus `ai_chat_sessions`.
class HiveAiChatSessionStore implements AiChatSessionStore {
  const HiveAiChatSessionStore({
    this.boxName = HiveService.aiChatSessionsBoxName,
  });

  final String boxName;

  Future<Box<dynamic>> _openBox() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<dynamic>(boxName);
    }
    return Hive.openBox<dynamic>(boxName);
  }

  @override
  Future<Map<String, dynamic>> readAll() async {
    final box = await _openBox();
    final entries = <String, dynamic>{};
    for (final key in box.keys) {
      entries[key.toString()] = box.get(key);
    }
    return entries;
  }

  @override
  Future<void> put(String id, Map<String, dynamic> data) async {
    final box = await _openBox();
    await box.put(id, data);
  }

  @override
  Future<void> delete(String id) async {
    final box = await _openBox();
    await box.delete(id);
  }

  @override
  Future<void> deleteAll(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    final box = await _openBox();
    await box.deleteAll(ids);
  }

  @override
  Future<void> clear() async {
    final box = await _openBox();
    await box.clear();
  }
}

/// Mengelola penyimpanan riwayat chatroom Asisten AI di Hive (offline-first).
///
/// Menyimpan maksimal [maxSessions] (30) sesi terbaru dan melewati entri yang
/// korup dengan aman tanpa membuat seluruh riwayat gagal dimuat.
class AiChatHistoryService {
  static const int maxSessions = 30;

  AiChatHistoryService({AiChatSessionStore? store})
    : _store = store ?? const HiveAiChatSessionStore();

  final AiChatSessionStore _store;

  Future<List<AiChatSession>> loadSessions() async {
    final rawEntries = await _store.readAll();
    final sessions = <AiChatSession>[];

    for (final entry in rawEntries.entries) {
      try {
        final rawValue = entry.value;
        Map<dynamic, dynamic>? map;
        if (rawValue is Map) {
          map = rawValue;
        } else if (rawValue is String) {
          final decoded = jsonDecode(rawValue);
          if (decoded is Map) {
            map = decoded;
          }
        }
        if (map == null) {
          throw const FormatException('Format sesi bukan Map.');
        }
        sessions.add(AiChatSession.fromStorageMap(map));
      } catch (error) {
        AppLogger.warn(
          'AI_HISTORY',
          'Melewati entri riwayat korup key=${entry.key}',
          error,
        );
      }
    }

    sessions.sort(_compareNewestFirst);
    return List<AiChatSession>.unmodifiable(sessions);
  }

  Future<void> saveSession(AiChatSession session) async {
    await _store.put(session.id, session.toStorageMap());
    final all = await loadSessions();
    if (all.length > maxSessions) {
      final staleIds = all.sublist(maxSessions).map((s) => s.id);
      await _store.deleteAll(staleIds);
    }
  }

  Future<void> deleteSession(String id) async {
    await _store.delete(id);
  }

  Future<void> clearAll() async {
    await _store.clear();
  }

  static int _compareNewestFirst(AiChatSession a, AiChatSession b) {
    final byUpdated = b.updatedAt.compareTo(a.updatedAt);
    if (byUpdated != 0) return byUpdated;
    return b.createdAt.compareTo(a.createdAt);
  }
}
