import 'dart:async';

import '../models/ai_chat.dart';
import 'ai_service.dart';

/// Mock AI Gateway untuk fase slicing UI.
///
/// Menunda setiap jawaban [latency] (default 2 detik) agar state loading
/// terlihat, lalu mengembalikan data dummy. Prompt yang mengandung "error"
/// atau "timeout" menghasilkan error `GATEWAY_TIMEOUT` yang bisa di-retry.
class MockAiService implements AiService {
  final Duration latency;

  Timer? _timer;
  Completer<AiChatResponse>? _pending;

  MockAiService({this.latency = const Duration(seconds: 2)});

  @override
  Future<AiChatResponse> send(AiChatRequest request) {
    _cancelPending();

    final completer = Completer<AiChatResponse>();
    _pending = completer;
    _timer = Timer(latency, () {
      if (completer.isCompleted) return;
      _pending = null;
      _timer = null;
      completer.complete(_buildResponse(request.message));
    });
    return completer.future;
  }

  @override
  void cancel() {
    _cancelPending();
  }

  void _cancelPending() {
    _timer?.cancel();
    _timer = null;

    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(const AiChatCancelled());
    }
  }

  AiChatResponse _buildResponse(String prompt) {
    final normalized = prompt.toLowerCase();

    if (normalized.contains('error') || normalized.contains('timeout')) {
      return const AiChatError(
        code: 'GATEWAY_TIMEOUT',
        message: 'Permintaan melewati batas waktu atau batas akses sementara.',
        retryable: true,
        retryAfterSeconds: 8,
      );
    }

    if (normalized.contains('jatah') ||
        normalized.contains('gajian') ||
        normalized.contains('aman')) {
      return _allowanceResponse;
    }

    if (normalized.contains('kategori') ||
        normalized.contains('hemat') ||
        normalized.contains('paling')) {
      return _categoryResponse;
    }

    return _weeklyResponse;
  }

  static const List<AiSuggestedAction> _actions = [
    AiSuggestedAction(
      id: 'copy',
      label: 'Salin',
      type: AiSuggestedActionType.copy,
    ),
    AiSuggestedAction(
      id: 'regenerate',
      label: 'Buat Ulang',
      type: AiSuggestedActionType.regenerate,
    ),
    AiSuggestedAction(
      id: 'open_statistics',
      label: 'Statistik',
      type: AiSuggestedActionType.openStatistics,
    ),
  ];

  static const AiChatSuccess _weeklyResponse = AiChatSuccess(
    reply:
        'Pengeluaran Minggu 3 naik karena 3 transaksi di luar pola rutin pada '
        'pos Makanan dan Transportasi. Menahan 1–2 pesanan minggu depan '
        'menjaga jatah harianmu tetap aman.',
    insightCard: AiInsightCard(
      title: 'Pengeluaran Minggu 3',
      deltaLabel: '+24% vs rata-rata',
      deltaTone: AiInsightTone.negative,
      value: 'Rp 520.000',
      subvalue: 'Rata-rata Rp 418.000',
      rows: [
        AiInsightRow(label: 'Makanan (3 transaksi)', value: '–Rp 210.000'),
        AiInsightRow(
          label: 'Target jatah harian baru',
          value: '+Rp 95.000/hr',
          tone: AiInsightTone.positive,
        ),
      ],
    ),
    suggestedActions: _actions,
  );

  static const AiChatSuccess _allowanceResponse = AiChatSuccess(
    reply:
        'Sisa kas periode ini masih aman. Dengan 12 hari menuju gajian, '
        'jatah harianmu sekitar Rp 95.000 agar saldo tidak minus.',
    insightCard: AiInsightCard(
      title: 'Sisa Jatah Aman',
      deltaLabel: '12 hari lagi',
      deltaTone: AiInsightTone.positive,
      value: 'Rp 1.140.000',
      subvalue: 'Jatah harian Rp 95.000',
      rows: [
        AiInsightRow(label: 'Sampai gajian', value: 'Rp 1.140.000'),
        AiInsightRow(
          label: 'Batas harian',
          value: 'Rp 95.000/hr',
          tone: AiInsightTone.positive,
        ),
      ],
    ),
    suggestedActions: _actions,
  );

  static const AiChatSuccess _categoryResponse = AiChatSuccess(
    reply:
        'Makanan paling bisa dihemat: 3 transaksi minggu ini berada di luar '
        'pola rutin. Mengganti 2 pesanan bisa menghemat sekitar Rp 210.000.',
    insightCard: AiInsightCard(
      title: 'Kategori Paling Bisa Dihemat',
      deltaLabel: '–Rp 210.000',
      deltaTone: AiInsightTone.negative,
      value: 'Makanan',
      subvalue: '3 transaksi di luar pola',
      rows: [
        AiInsightRow(
          label: 'Potensi hemat',
          value: 'Rp 210.000',
          tone: AiInsightTone.positive,
        ),
        AiInsightRow(
          label: 'Efek ke jatah',
          value: '+Rp 95.000/hr',
          tone: AiInsightTone.positive,
        ),
      ],
    ),
    suggestedActions: _actions,
  );
}
