import 'ai_chat.dart';

/// Satu sesi percakapan Asisten Keuangan yang disimpan offline di Hive.
class AiChatSession {
  const AiChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<AiChatMessage> messages;

  /// Membentuk judul otomatis ~40 karakter dari pesan perdana user.
  static String buildTitle(String rawPrompt, {int maxLength = 40}) {
    final normalized = rawPrompt.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return 'Percakapan Baru';

    final runes = normalized.runes.toList(growable: false);
    if (runes.length <= maxLength) return normalized;

    final truncated = String.fromCharCodes(runes.take(maxLength)).trimRight();
    return '$truncated...';
  }

  AiChatSession copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<AiChatMessage>? messages,
  }) {
    return AiChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'messages': messages.map((entry) => entry.toStorageMap()).toList(),
  };

  factory AiChatSession.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final rawId = json['id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException('ID sesi AI tidak valid.');
    }

    final createdAt = _parseDateTime(json['createdAt']);
    final updatedAt = _parseDateTime(json['updatedAt']);
    if (createdAt == null || updatedAt == null) {
      throw const FormatException('Timestamp sesi AI tidak valid.');
    }

    final rawMessages = json['messages'];
    if (rawMessages is! List) {
      throw const FormatException('Daftar pesan sesi AI tidak valid.');
    }

    final parsedMessages = <AiChatMessage>[];
    for (final item in rawMessages) {
      if (item is! Map) {
        throw const FormatException('Elemen pesan sesi AI korup.');
      }
      parsedMessages.add(AiChatMessage.fromStorageMap(item));
    }

    final rawTitle = json['title'];
    final title =
        rawTitle is String && rawTitle.trim().isNotEmpty
            ? rawTitle.trim()
            : buildTitle(
              parsedMessages
                  .where((m) => m.role == 'user')
                  .map((m) => m.text)
                  .firstOrNull ??
                  '',
            );

    return AiChatSession(
      id: rawId.trim(),
      title: title,
      createdAt: createdAt,
      updatedAt: updatedAt,
      messages: List<AiChatMessage>.unmodifiable(parsedMessages),
    );
  }

  static DateTime? _parseDateTime(dynamic raw) {
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    return null;
  }
}
