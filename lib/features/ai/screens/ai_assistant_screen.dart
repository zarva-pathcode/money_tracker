import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/features/ai/widgets/ai_agentic_cards.dart';
import 'package:money_tracker/features/planner/widgets/plan_allocation_editor_sheet.dart';
import 'package:money_tracker/models/agentic_execution_receipt.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/providers/ai_chat_provider.dart';
import 'package:money_tracker/providers/byok_provider.dart';
import 'package:money_tracker/providers/financial_plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/agentic_plan_executor.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/ai_prompt_guard.dart';
import 'package:money_tracker/utils/app_logger.dart';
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

  T? _readOptional<T>(BuildContext context) {
    try {
      return Provider.of<T>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.deepInk,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  Future<void> _submitAskUser(int messageIndex, String replyText) async {
    if (!mounted) return;
    await context.read<AiChatProvider>().submitAskUserAnswer(
      messageIndex,
      replyText,
    );
  }

  Future<void> _executeProposal(
    int messageIndex,
    ChatAction action,
    List<ChatRecurringSuggestion> selectedRecurring,
  ) async {
    if (!mounted) return;
    final executor = _readOptional<AgenticPlanExecutor>(context);
    if (executor == null) {
      _showSnack('Fitur eksekusi rencana belum tersedia.');
      return;
    }
    final provider = context.read<AiChatProvider>();
    try {
      final receipt = await executor.executeProposal(
        action: action,
        selectedRecurringSuggestions: selectedRecurring,
      );
      if (!mounted) return;
      await provider.recordActionOutcome(
        messageIndex,
        ChatActionStatus.applied,
        receipt: receipt,
      );
      if (!mounted) return;
      _showSnack('Rencana berhasil diterapkan.');
    } catch (error, stackTrace) {
      AppLogger.error('AI', 'Eksekusi proposal gagal', error, stackTrace);
      _showSnack(
        'Rencana belum bisa diterapkan dan tidak ada perubahan yang '
        'disimpan. Coba lagi sebentar.',
      );
    }
  }

  Future<void> _rollbackProposal(
    int messageIndex,
    AgenticExecutionReceipt receipt,
  ) async {
    if (!mounted) return;
    final executor = _readOptional<AgenticPlanExecutor>(context);
    if (executor == null) {
      _showSnack('Fitur pembatalan perubahan belum tersedia.');
      return;
    }
    final provider = context.read<AiChatProvider>();
    try {
      final updated = await executor.rollbackExecution(receipt);
      if (!mounted) return;
      await provider.recordActionOutcome(
        messageIndex,
        ChatActionStatus.rolledBack,
        receipt: updated,
      );
      if (!mounted) return;
      _showSnack(
        updated.hasRollbackNotes
            ? updated.rollbackNotes.join('\n')
            : 'Perubahan berhasil dibatalkan.',
      );
    } catch (error, stackTrace) {
      AppLogger.error('AI', 'Rollback proposal gagal', error, stackTrace);
      _showSnack('Perubahan belum bisa dibatalkan. Coba lagi sebentar.');
    }
  }

  Future<void> _adjustProposal(
    int messageIndex,
    ChatAction action,
    AgenticProposalHydration hydration,
  ) async {
    if (!mounted) return;
    final AiPlannerOptionDraft? original;
    if (action is ChatProposePlanAction) {
      original = action.planOption;
    } else if (action is ChatProposeRevisionAction) {
      original = action.revisedOption;
    } else {
      original = null;
    }
    if (original == null) return;
    final result = await showPlanAllocationEditorSheet(
      context,
      option: hydration.option,
      input: hydration.input,
      diagnosis: hydration.diagnosis,
      title: 'Ubah Porsi Manual',
      saveLabel: 'Simpan Porsi',
    );
    if (!mounted || result == null) return;
    final adjusted = AgenticPlanExecutor.draftFromEditedOption(
      original: original,
      edited: result.option,
    );
    await context.read<AiChatProvider>().updateProposalOption(
      messageIndex,
      adjusted,
    );
  }

  Widget? _actionWidgetFor(
    AiChatMessage message,
    int index,
    FinancialPlanProfile? activePlan,
  ) {
    final action = message.action;
    if (action == null || action is ChatAnswerOnlyAction) return null;
    if (action is ChatAskUserAction) {
      if (action.questions.isEmpty) return null;
      return AiAskUserCard(
        questions: action.questions,
        answered: message.answeredQuestions,
        onSubmit: (reply) => _submitAskUser(index, reply),
      );
    }
    if (action is ChatProposePlanAction ||
        action is ChatProposeRevisionAction) {
      return AiProposalCard(
        message: AiChatMessageCardData(
          action: action,
          status: message.actionStatus ?? ChatActionStatus.pending,
          executionReceipt: message.executionReceipt,
        ),
        messageIndex: index,
        activePlan: activePlan,
        onApprove: _executeProposal,
        onRollback: _rollbackProposal,
        onAdjustManual: _adjustProposal,
      );
    }
    return null;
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
    final activePlan =
        _readOptional<FinancialPlanProvider>(context)?.activePlan;
    Widget? actionBuilder(AiChatMessage message, int index) =>
        _actionWidgetFor(message, index, activePlan);
    switch (provider.status) {
      case AiChatStatus.loading:
        return AiLoadingView(
          prompt: provider.lastPrompt ?? '',
          mode: provider.mode,
          previousMessages: provider.history,
          actionBuilder: actionBuilder,
        );
      case AiChatStatus.success:
        final result = provider.success;
        if (result != null) {
          final history = provider.history;
          final currentMessage =
              history.isNotEmpty && history.last.role == 'model'
                  ? history.last
                  : null;
          final currentIndex = history.isNotEmpty ? history.length - 1 : -1;
          final prev =
              history.length > 2
                  ? history.sublist(0, history.length - 2)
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
            currentMessage: currentMessage,
            currentMessageIndex: currentIndex,
            actionBuilder: actionBuilder,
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
            actionBuilder: actionBuilder,
          );
        }
      case AiChatStatus.idle:
        break;
    }
    return AiIdleView(onPromptSelected: _submit);
  }
}
