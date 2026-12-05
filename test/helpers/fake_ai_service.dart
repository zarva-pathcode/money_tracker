import 'dart:async';

import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/services/ai_service.dart';

/// Layanan AI palsu yang bisa dikendalikan dari test.
class FakeAiService implements AiService {
  final List<AiChatRequest> requests = <AiChatRequest>[];
  final List<Completer<AiChatResponse>> _pending =
      <Completer<AiChatResponse>>[];
  bool cancelCalled = false;

  int get pendingCount => _pending.length;

  @override
  Future<AiChatResponse> send(AiChatRequest request) {
    requests.add(request);
    final completer = Completer<AiChatResponse>();
    _pending.add(completer);
    return completer.future;
  }

  @override
  void cancel() {
    cancelCalled = true;
  }

  void completeLast(AiChatResponse response) {
    if (_pending.isEmpty) {
      throw StateError('Tidak ada request yang menunggu.');
    }
    final completer = _pending.removeLast();
    if (!completer.isCompleted) completer.complete(response);
  }
}
