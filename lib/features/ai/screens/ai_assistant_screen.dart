import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/ai_prompt_guard.dart';
import 'package:money_tracker/utils/period_helper.dart';

import '../widgets/ai_chat_history_sheet.dart';
import '../widgets/ai_error_view.dart';
import '../widgets/ai_idle_view.dart';
import '../widgets/ai_input_bar.dart';
import '../widgets/ai_loading_view.dart';
import '../widgets/ai_result_view.dart';
import '../widgets/ai_top_bar.dart';

/// Layar Asisten Keuangan dengan empat state: idle, loading, result, error.
///
/// `onOpenStatistics` dipanggil setelah layar ditutup, sehingga pemanggil bisa
/// memindahkan pengguna ke tab Statistik tanpa membuat instance laporan baru.
class AiAssistantScreen extends StatefulWidget {
  final VoidCallback? onOpenStatistics;
  final String? initialPrompt;

  const AiAssistantScreen({
    super.key,
    this.onOpenStatistics,
    this.initialPrompt,
  });

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  int _lastHandledReplySequence = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPrompt?.trim();
    if (initial != null && initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<AiChatProvider>();
        provider.startNewSession();
        provider.ask(initial);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String prompt) {
    final trimmed = prompt.trim();
    final provider = context.read<AiChatProvider>();
    if (provider.isLoading) return;

    final validationError = AiPromptGuard.validate(trimmed);
    if (validationError != null) {
      provider.ask(trimmed);
      _showValidationMessage(validationError);
      return;
    }

    _controller.clear();
    FocusScope.of(context).unfocus();
    provider.ask(trimmed);
  }

  void _showValidationMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            key: const Key('ai_prompt_validation'),
            style: const TextStyle(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.deepInk,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  void _newChat() {
    context.read<AiChatProvider>().startNewSession();
    _controller.clear();
    FocusScope.of(context).unfocus();
  }

  void _openHistory() {
    FocusScope.of(context).unfocus();
    showAiChatHistorySheet(context);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Jawaban disalin.',
            style: TextStyle(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.deepInk,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openStatistics() {
    Navigator.of(context).pop();
    widget.onOpenStatistics?.call();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AiChatProvider>();
    final byok = context.watch<ByokProvider>();
    final payDay = context.select<SettingsProvider, int>(
      (settings) => settings.periodStartDay,
    );
    final remainingQuota = context.select<SettingsProvider, int?>(
      (settings) => settings.lastKnownChatQuota,
    );
    final quotaLimit = context.select<SettingsProvider, int?>(
      (settings) => settings.lastKnownChatQuotaLimit,
    );
    final quotaReferenceMax = context.select<SettingsProvider, int?>(
      (settings) => settings.chatQuotaReferenceMax,
    );
    final periodLabel = PeriodHelper.formatPeriodRange(
      payDay,
    ).replaceFirst(' - ', ' – ');

    if (provider.isFreshReply &&
        provider.replySequence != _lastHandledReplySequence) {
      _lastHandledReplySequence = provider.replySequence;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) HapticFeedback.lightImpact();
      });
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: true,
      body: PastelMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              AiTopBar(
                periodLabel: periodLabel,
                onBack: () => Navigator.of(context).pop(),
                onOpenHistory: _openHistory,
                onNewChat: _newChat,
              ),
              Expanded(
                child: FadeThroughSwitcher(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.topCenter,
                  child: KeyedSubtree(
                    key: ValueKey(
                      '${provider.status}_${provider.activeSessionId ?? 'new'}',
                    ),
                    child: _bodyFor(provider),
                  ),
                ),
              ),
              AiInputBar(
                controller: _controller,
                isLoading: provider.isLoading,
                mode: provider.mode,
                onModeChanged: provider.setMode,
                isByok: byok.isActive,
                remainingQuota: remainingQuota,
                quotaLimit: quotaLimit,
                quotaReferenceMax: quotaReferenceMax,
                onChanged: (_) => provider.clearPromptValidation(),
                onSubmit: _submit,
                onStop: provider.cancel,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bodyFor(AiChatProvider provider) {
    switch (provider.status) {
      case AiChatStatus.loading:
        return AiLoadingView(
          prompt: provider.lastPrompt ?? '',
          mode: provider.mode,
          previousMessages: provider.history,
        );
      case AiChatStatus.success:
        final result = provider.success;
        if (result != null) {
          final prev =
              provider.history.length > 2
                  ? provider.history.sublist(0, provider.history.length - 2)
                  : const [];
          return AiResultView(
            prompt: provider.lastPrompt ?? '',
            result: result,
            mode: provider.mode,
            previousMessages: List.unmodifiable(prev),
            thinkingDuration: provider.lastThinkingDuration,
            animateReply: provider.isFreshReply,
            replySequence: provider.replySequence,
            onCopy: _copy,
            onRegenerate: provider.retry,
            onOpenStatistics: _openStatistics,
          );
        }
      case AiChatStatus.error:
        final error = provider.error;
        if (error != null) {
          return AiErrorView(
            prompt: provider.lastPrompt ?? '',
            error: error,
            previousMessages: provider.history,
            onRetry: provider.retry,
            onOpenStatistics: _openStatistics,
          );
        }
      case AiChatStatus.idle:
        break;
    }
    return AiIdleView(onPromptSelected: _submit);
  }
}
