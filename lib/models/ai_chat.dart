/// Kontrak data Asisten Keuangan.
///
/// Nama field JSON mengikuti kontrak AI Gateway: `insight_card`,
/// `suggested_actions`, dan `retry_after_seconds`. Model tetap camelCase di
/// Dart agar konsisten dengan model lain di proyek ini.
library;

import 'agentic_execution_receipt.dart';
import 'byok_config.dart';
import '../features/ai/models/chat_action.dart';

String? _stringOrNull(dynamic value) {
  if (value is String && value.trim().isNotEmpty) return value;
  return null;
}

Map<String, dynamic> _mapOrEmpty(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

int? _parseNonNegativeQuota(dynamic value) {
  if (value is num && value.isFinite && value >= 0) {
    return value.toInt();
  }
  return null;
}

int? _parsePositiveQuota(dynamic value) {
  if (value is num && value.isFinite && value > 0) {
    return value.toInt();
  }
  return null;
}

/// Satu pesan dalam riwayat percakapan.
class AiChatMessage {
  final String role;
  final String text;
  final AiInsightCard? insightCard;
  final List<AiSuggestedAction> suggestedActions;
  final AiResponseMeta? meta;
  final ChatAction? action;
  final ChatActionStatus? actionStatus;
  final bool answeredQuestions;
  final AgenticExecutionReceipt? executionReceipt;

  const AiChatMessage({
    required this.role,
    required this.text,
    this.insightCard,
    this.suggestedActions = const <AiSuggestedAction>[],
    this.meta,
    this.action,
    this.actionStatus,
    this.answeredQuestions = false,
    this.executionReceipt,
  });

  bool get isProposal =>
      action is ChatProposePlanAction || action is ChatProposeRevisionAction;

  AiChatMessage copyWith({
    ChatAction? action,
    ChatActionStatus? actionStatus,
    bool? answeredQuestions,
    AgenticExecutionReceipt? executionReceipt,
  }) {
    return AiChatMessage(
      role: role,
      text: text,
      insightCard: insightCard,
      suggestedActions: suggestedActions,
      meta: meta,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      answeredQuestions: answeredQuestions ?? this.answeredQuestions,
      executionReceipt: executionReceipt ?? this.executionReceipt,
    );
  }

  /// Payload ringkas untuk kontrak request HTTP `/v1/chat`.
  Map<String, dynamic> toJson() => {'role': role, 'text': text};

  /// Serialisasi penuh untuk penyimpanan riwayat offline di Hive.
  Map<String, dynamic> toStorageMap() => <String, dynamic>{
    'role': role,
    'text': text,
    if (insightCard != null) 'insight_card': insightCard!.toJson(),
    if (suggestedActions.isNotEmpty)
      'suggested_actions':
          suggestedActions.map((action) => action.toJson()).toList(),
    if (meta != null) 'meta': meta!.toJson(),
    if (action != null) 'action': action!.toJson(),
    if (actionStatus != null) 'actionStatus': actionStatus!.wireName,
    if (answeredQuestions) 'answeredQuestions': true,
    if (executionReceipt != null)
      'executionReceipt': executionReceipt!.toJson(),
  };

  factory AiChatMessage.fromStorageMap(Map<dynamic, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);
    final role = _stringOrNull(json['role']);
    final rawText = json['text'];
    if ((role != 'user' && role != 'model') || rawText is! String) {
      throw const FormatException('Entri pesan AI tidak valid.');
    }

    final rawActions = json['suggested_actions'];
    final actions =
        rawActions is List
            ? rawActions
                .map(AiSuggestedAction.fromJson)
                .toList(growable: false)
            : const <AiSuggestedAction>[];
    final rawInsight = json['insight_card'];
    final rawMeta = json['meta'];

    ChatAction? parsedAction;
    if (json.containsKey('action')) {
      parsedAction = ChatAction.fromJson(json['action']);
    }
    var status = ChatActionStatus.fromWire(json['actionStatus']);
    if ((parsedAction is ChatProposePlanAction ||
            parsedAction is ChatProposeRevisionAction) &&
        status == null) {
      status = ChatActionStatus.pending;
    }
    final rawReceipt = json['executionReceipt'];

    return AiChatMessage(
      role: role!,
      text: rawText,
      insightCard:
          rawInsight is Map
              ? AiInsightCard.fromJson(Map<String, dynamic>.from(rawInsight))
              : null,
      suggestedActions: actions,
      meta:
          rawMeta is Map
              ? AiResponseMeta.fromJson(Map<String, dynamic>.from(rawMeta))
              : null,
      action: parsedAction,
      actionStatus: status,
      answeredQuestions: json['answeredQuestions'] == true,
      executionReceipt: AgenticExecutionReceipt.fromJson(rawReceipt),
    );
  }
}

/// Mode model AI: cepat atau penalaran lebih dalam.
enum AiChatMode { fast, thinking }

/// Metadata respons AI Gateway.
class AiResponseMeta {
  const AiResponseMeta({
    this.modeUsed = AiChatMode.fast,
    this.providerUsed,
    this.isFallback = false,
    this.isByok = false,
  });

  final AiChatMode modeUsed;
  final String? providerUsed;
  final bool isFallback;
  final bool isByok;

  ByokProviderType get providerType =>
      ByokProviderType.fromWireName(providerUsed);

  factory AiResponseMeta.fromJson(Map<String, dynamic> json) {
    return AiResponseMeta(
      modeUsed:
          _stringOrNull(json['modeUsed']) == 'thinking'
              ? AiChatMode.thinking
              : AiChatMode.fast,
      providerUsed: _stringOrNull(json['providerUsed']),
      isFallback: json['isFallback'] == true,
      isByok: json['isByok'] == true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'modeUsed': modeUsed.name,
    if (providerUsed != null) 'providerUsed': providerUsed,
    'isFallback': isFallback,
    'isByok': isByok,
  };
}

/// Request ke AI Gateway.
class AiChatRequest {
  final String message;
  final List<AiChatMessage> history;
  final Map<String, dynamic> financialContext;
  final AiChatMode mode;

  const AiChatRequest({
    required this.message,
    this.history = const <AiChatMessage>[],
    this.financialContext = const <String, dynamic>{},
    this.mode = AiChatMode.fast,
  });

  Map<String, dynamic> toJson() => {
    'message': message,
    'mode': mode.name,
    if (history.isNotEmpty)
      'history': history.map((entry) => entry.toJson()).toList(),
    'financialContext': financialContext,
  };
}

/// Nada warna untuk angka di kartu insight.
enum AiInsightTone { neutral, positive, negative }

/// Satu baris rincian di dalam kartu insight.
class AiInsightRow {
  final String label;
  final String value;
  final AiInsightTone tone;

  const AiInsightRow({
    required this.label,
    required this.value,
    this.tone = AiInsightTone.neutral,
  });

  factory AiInsightRow.fromJson(Map<String, dynamic> json) {
    return AiInsightRow(
      label: _stringOrNull(json['label']) ?? '-',
      value: _stringOrNull(json['value']) ?? '-',
      tone: _toneFromJson(_stringOrNull(json['tone'])),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'label': label,
    'value': value,
    'tone': tone.name,
  };
}

/// Kartu insight opsional yang menyertai jawaban asisten.
class AiInsightCard {
  final String title;
  final String? deltaLabel;
  final AiInsightTone deltaTone;
  final String value;
  final String? subvalue;
  final List<AiInsightRow> rows;

  const AiInsightCard({
    required this.title,
    this.deltaLabel,
    this.deltaTone = AiInsightTone.negative,
    required this.value,
    this.subvalue,
    this.rows = const <AiInsightRow>[],
  });

  factory AiInsightCard.fromJson(Map<String, dynamic> json) {
    final rawRows = json['rows'];
    final rows =
        rawRows is List
            ? rawRows
                .whereType<Map>()
                .map(
                  (row) =>
                      AiInsightRow.fromJson(Map<String, dynamic>.from(row)),
                )
                .toList(growable: false)
            : const <AiInsightRow>[];

    return AiInsightCard(
      title: _stringOrNull(json['title']) ?? 'Ringkasan',
      deltaLabel:
          _stringOrNull(json['delta_label']) ?? _stringOrNull(json['delta']),
      deltaTone: _toneFromJson(_stringOrNull(json['delta_tone'])),
      value: _stringOrNull(json['value']) ?? '-',
      subvalue:
          _stringOrNull(json['subvalue']) ?? _stringOrNull(json['sub_value']),
      rows: rows,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'title': title,
    if (deltaLabel != null) 'delta_label': deltaLabel,
    'delta_tone': deltaTone.name,
    'value': value,
    if (subvalue != null) 'subvalue': subvalue,
    if (rows.isNotEmpty) 'rows': rows.map((row) => row.toJson()).toList(),
  };
}

/// Jenis aksi yang bisa dijalankan dari jawaban asisten.
enum AiSuggestedActionType { copy, regenerate, openStatistics, custom }

/// Tombol aksi yang disarankan AI Gateway.
class AiSuggestedAction {
  final String id;
  final String label;
  final AiSuggestedActionType type;

  const AiSuggestedAction({
    required this.id,
    required this.label,
    required this.type,
  });

  factory AiSuggestedAction.fromJson(dynamic raw) {
    if (raw is String) {
      return AiSuggestedAction(
        id: raw,
        label: raw,
        type: AiSuggestedActionType.custom,
      );
    }

    final json = _mapOrEmpty(raw);
    final rawType =
        _stringOrNull(json['type']) ?? _stringOrNull(json['action']);
    final type = _actionTypeFromJson(rawType);
    final label =
        _stringOrNull(json['label']) ??
        _defaultActionLabel(type) ??
        _stringOrNull(json['id']) ??
        'Aksi';

    return AiSuggestedAction(
      id: _stringOrNull(json['id']) ?? rawType ?? label,
      label: label,
      type: type,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'label': label,
    'type': switch (type) {
      AiSuggestedActionType.copy => 'copy',
      AiSuggestedActionType.regenerate => 'regenerate',
      AiSuggestedActionType.openStatistics => 'open_statistics',
      AiSuggestedActionType.custom => 'custom',
    },
  };
}

/// Response sukses dari AI Gateway.
class AiChatSuccess extends AiChatResponse {
  final String reply;
  final AiInsightCard? insightCard;
  final List<AiSuggestedAction> suggestedActions;
  final int? remainingQuota;
  final int? quotaLimit;
  final AiResponseMeta? meta;
  final ChatAction action;

  const AiChatSuccess({
    required this.reply,
    this.insightCard,
    this.suggestedActions = const <AiSuggestedAction>[],
    this.remainingQuota,
    this.quotaLimit,
    this.meta,
    this.action = const ChatAnswerOnlyAction(),
  });

  factory AiChatSuccess.fromJson(Map<String, dynamic> json) {
    final rawActions = json['suggested_actions'];
    final actions =
        rawActions is List
            ? rawActions.map(AiSuggestedAction.fromJson).toList(growable: false)
            : const <AiSuggestedAction>[];
    final rawInsight = json['insight_card'];

    return AiChatSuccess(
      reply: _stringOrNull(json['reply']) ?? '',
      insightCard:
          rawInsight is Map
              ? AiInsightCard.fromJson(Map<String, dynamic>.from(rawInsight))
              : null,
      suggestedActions: actions,
      remainingQuota: _parseNonNegativeQuota(
        json['remainingQuota'] ?? json['remaining_quota'],
      ),
      quotaLimit: _parsePositiveQuota(
        json['quotaLimit'] ??
            json['quota_limit'] ??
            json['dailyLimit'] ??
            json['daily_limit'],
      ),
      meta:
          json['meta'] is Map
              ? AiResponseMeta.fromJson(
                Map<String, dynamic>.from(json['meta'] as Map),
              )
              : null,
      action: ChatAction.fromJson(json['action']),
    );
  }
}

/// Response error dari AI Gateway.
class AiChatError extends AiChatResponse {
  final String code;
  final String message;
  final bool retryable;
  final int? retryAfterSeconds;

  const AiChatError({
    required this.code,
    required this.message,
    required this.retryable,
    this.retryAfterSeconds,
  });

  factory AiChatError.fromJson(Map<String, dynamic> json) {
    final rawRetry = json['retry_after_seconds'];
    return AiChatError(
      code: _stringOrNull(json['code']) ?? 'UNKNOWN_ERROR',
      message:
          _stringOrNull(json['message']) ??
          'Asisten belum bisa menjawab. Coba lagi sebentar.',
      retryable: json['retryable'] == true,
      retryAfterSeconds:
          rawRetry is num && rawRetry.isFinite ? rawRetry.round() : null,
    );
  }
}

/// Penanda request dibatalkan pengguna; bukan error yang perlu ditampilkan.
class AiChatCancelled extends AiChatResponse {
  const AiChatCancelled();
}

/// Hasil terpadu dari [AiService].
sealed class AiChatResponse {
  const AiChatResponse();
}

AiInsightTone _toneFromJson(String? raw) {
  return switch (raw) {
    'positive' || 'positive_tone' => AiInsightTone.positive,
    'negative' || 'negative_tone' => AiInsightTone.negative,
    _ => AiInsightTone.neutral,
  };
}

AiSuggestedActionType _actionTypeFromJson(String? raw) {
  return switch (raw) {
    'copy' => AiSuggestedActionType.copy,
    'regenerate' || 'retry' => AiSuggestedActionType.regenerate,
    'open_statistics' ||
    'openStatistics' ||
    'statistics' => AiSuggestedActionType.openStatistics,
    _ => AiSuggestedActionType.custom,
  };
}

String? _defaultActionLabel(AiSuggestedActionType type) {
  return switch (type) {
    AiSuggestedActionType.copy => 'Salin',
    AiSuggestedActionType.regenerate => 'Buat Ulang',
    AiSuggestedActionType.openStatistics => 'Statistik',
    AiSuggestedActionType.custom => null,
  };
}
