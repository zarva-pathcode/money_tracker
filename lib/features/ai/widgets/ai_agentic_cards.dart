import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:money_tracker/features/ai/models/chat_action.dart';
import 'package:money_tracker/models/agentic_execution_receipt.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/agentic_plan_executor.dart';
import 'package:money_tracker/services/plan_revision_diff.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/planner_text_sanitizer.dart';

import 'ai_thread_parts.dart';

/// Kartu pertanyaan terstruktur (`ask_user`) di dalam bubble AI.
class AiAskUserCard extends StatefulWidget {
  const AiAskUserCard({
    super.key,
    required this.questions,
    required this.answered,
    required this.onSubmit,
  });

  final List<PlannerFollowUpQuestion> questions;
  final bool answered;
  final Future<void> Function(String replyText) onSubmit;

  @override
  State<AiAskUserCard> createState() => _AiAskUserCardState();
}

class _AiAskUserCardState extends State<AiAskUserCard> {
  final Map<String, Set<String>> _selected = <String, Set<String>>{};
  final Map<String, TextEditingController> _otherControllers =
      <String, TextEditingController>{};
  final Map<String, bool> _otherEnabled = <String, bool>{};
  String? _feedback;
  bool _sending = false;

  @override
  void dispose() {
    for (final controller in _otherControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String id) {
    return _otherControllers.putIfAbsent(id, TextEditingController.new);
  }

  Set<String> _selectionFor(String id) {
    return _selected.putIfAbsent(id, () => <String>{});
  }

  void _toggleOption(PlannerFollowUpQuestion q, String option) {
    if (_sending || widget.answered) return;
    HapticFeedback.selectionClick();
    final selection = _selectionFor(q.id);
    setState(() {
      _feedback = null;
      if (q.type == 'single_choice') {
        if (selection.contains(option)) {
          selection.clear();
        } else {
          selection
            ..clear()
            ..add(option);
        }
        return;
      }
      if (selection.contains(option)) {
        selection.remove(option);
      } else {
        if (selection.length >= q.maxSelect) {
          _feedback = 'Maksimal ${q.maxSelect} pilihan untuk pertanyaan ini.';
          return;
        }
        selection.add(option);
      }
    });
  }

  bool _hasAnswer(PlannerFollowUpQuestion q) {
    final selection = _selectionFor(q.id);
    if (selection.isNotEmpty) return true;
    if (q.type == 'text' || q.allowOther) {
      final text = PlannerTextSanitizer.sanitize(
        _controllerFor(q.id).text,
        maxLength: 200,
      );
      return text.isNotEmpty;
    }
    return false;
  }

  String _answerFor(PlannerFollowUpQuestion q) {
    final parts = <String>[..._selectionFor(q.id)];
    if (q.type == 'text' || q.allowOther) {
      final text = PlannerTextSanitizer.sanitize(
        _controllerFor(q.id).text,
        maxLength: 200,
      );
      if (text.isNotEmpty) parts.add(text);
    }
    return parts.join(', ');
  }

  Future<void> _submit() async {
    if (_sending || widget.answered) return;
    for (final q in widget.questions) {
      if (!_hasAnswer(q)) {
        setState(() {
          _feedback =
              q.type == 'text' || q.allowOther
                  ? 'Pilih atau isi jawaban untuk semua pertanyaan.'
                  : 'Pilih minimal satu jawaban untuk semua pertanyaan.';
        });
        return;
      }
    }
    final lines = <String>[];
    for (final q in widget.questions) {
      final answer = _answerFor(q);
      if (answer.isEmpty) continue;
      lines.add('${q.question} $answer');
    }
    if (lines.isEmpty) {
      setState(() => _feedback = 'Jawaban belum diisi.');
      return;
    }
    setState(() {
      _sending = true;
      _feedback = null;
    });
    try {
      await widget.onSubmit(lines.join('\n'));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.answered) {
      return Container(
        key: const Key('ai_ask_user_answered'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.trackNeutral.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.trackNeutral),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: AppTheme.emeraldPositive,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pertanyaan sudah dijawab.',
                style: TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const Key('ai_ask_user_card'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < widget.questions.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _buildQuestion(widget.questions[i]),
          ],
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(
              _feedback!,
              key: const Key('ai_ask_feedback'),
              style: const TextStyle(
                color: AppTheme.redDanger,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('ai_ask_submit_button'),
            onPressed: _sending ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.deepInk,
              foregroundColor: AppTheme.white,
              minimumSize: const Size.fromHeight(44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: const StadiumBorder(),
            ),
            child: Text(
              _sending ? 'Mengirim...' : 'Kirim Jawaban',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion(PlannerFollowUpQuestion q) {
    final selection = _selectionFor(q.id);
    final showOther = q.type == 'text' || q.allowOther;
    final otherActive = q.type == 'text' || (_otherEnabled[q.id] == true);
    return Column(
      key: Key('ai_ask_question_${q.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          q.question,
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 13.5,
            height: 19 / 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (q.helperText != null && q.helperText!.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            q.helperText!.trim(),
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 11.5,
              height: 16 / 11.5,
            ),
          ),
        ],
        if (q.type == 'multiple_choice') ...[
          const SizedBox(height: 5),
          Text(
            '${selection.length} / ${q.maxSelect} dipilih',
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
        if (q.options.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in q.options)
                _AskChip(
                  key: Key('ai_ask_option_${q.id}_$option'),
                  label: option,
                  selected: selection.contains(option),
                  onTap: () => _toggleOption(q, option),
                ),
              if (q.type != 'text' && q.allowOther)
                _AskChip(
                  key: Key('ai_ask_other_chip_${q.id}'),
                  label: 'Lainnya...',
                  selected: _otherEnabled[q.id] == true,
                  onTap: () {
                    if (_sending) return;
                    setState(() {
                      _otherEnabled[q.id] = !(_otherEnabled[q.id] ?? false);
                      _feedback = null;
                    });
                  },
                ),
            ],
          ),
        ],
        if (showOther && otherActive) ...[
          const SizedBox(height: 8),
          TextField(
            key: Key('ai_ask_other_field_${q.id}'),
            controller: _controllerFor(q.id),
            enabled: !_sending,
            maxLines: 2,
            maxLength: 200,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
            onChanged: (_) {
              if (_feedback != null) setState(() => _feedback = null);
            },
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13,
              height: 18 / 13,
            ),
            decoration: InputDecoration(
              hintText:
                  q.type == 'text'
                      ? 'Tulis jawabanmu...'
                      : 'Tulis jawaban lainnya...',
              hintStyle: const TextStyle(color: AppTheme.mutedText),
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: AppTheme.scaffoldBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.trackNeutral),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.electricCobalt),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.trackNeutral),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AskChip extends StatelessWidget {
  const _AskChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color:
                selected
                    ? AppTheme.deepInk
                    : AppTheme.white.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppTheme.deepInk : AppTheme.trackNeutral,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? AppTheme.white : AppTheme.deepInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 16 / 12,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tipe aksi kartu proposal yang dipicu UI.
typedef AiApproveProposalCallback =
    Future<void> Function(
      int messageIndex,
      ChatAction action,
      List<ChatRecurringSuggestion> selectedRecurring,
    );

typedef AiRollbackProposalCallback =
    Future<void> Function(int messageIndex, AgenticExecutionReceipt receipt);

typedef AiAdjustProposalCallback =
    Future<void> Function(
      int messageIndex,
      ChatAction action,
      AgenticProposalHydration hydration,
    );

/// Kartu proposal interaktif (`propose_plan` / `propose_revision`).
class AiProposalCard extends StatefulWidget {
  const AiProposalCard({
    super.key,
    required this.message,
    required this.messageIndex,
    this.activePlan,
    this.onApprove,
    this.onRollback,
    this.onAdjustManual,
  });

  final AiChatMessageCardData message;
  final int messageIndex;
  final FinancialPlanProfile? activePlan;
  final AiApproveProposalCallback? onApprove;
  final AiRollbackProposalCallback? onRollback;
  final AiAdjustProposalCallback? onAdjustManual;

  @override
  State<AiProposalCard> createState() => _AiProposalCardState();
}

/// Data minimal kartu proposal agar widget tidak bergantung pada provider.
class AiChatMessageCardData {
  const AiChatMessageCardData({
    required this.action,
    required this.status,
    this.executionReceipt,
  });

  final ChatAction action;
  final ChatActionStatus status;
  final AgenticExecutionReceipt? executionReceipt;
}

class _AiProposalCardState extends State<AiProposalCard> {
  final Set<int> _uncheckedRecurring = <int>{};
  bool _detailsExpanded = true;
  bool _frameworkExpanded = false;
  bool _processing = false;

  @override
  void didUpdateWidget(covariant AiProposalCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message.status != widget.message.status) {
      _processing = false;
    }
    final action = widget.message.action;
    final count = _recurringFor(action).length;
    _uncheckedRecurring.removeWhere((index) => index >= count);
  }

  List<ChatRecurringSuggestion> _recurringFor(ChatAction action) {
    if (action is ChatProposePlanAction) {
      return action.inferredProfile.recurringSuggestions;
    }
    if (action is ChatProposeRevisionAction) {
      return action.recurringSuggestions;
    }
    return const <ChatRecurringSuggestion>[];
  }

  AiPlannerOptionDraft? _draftFor(ChatAction action) {
    if (action is ChatProposePlanAction) return action.planOption;
    if (action is ChatProposeRevisionAction) return action.revisedOption;
    return null;
  }

  Future<void> _approve(
    AiPlannerOptionDraft? draft,
    List<ChatRecurringSuggestion> recurring,
  ) async {
    if (_processing || widget.message.status != ChatActionStatus.pending) {
      return;
    }
    final callback = widget.onApprove;
    if (callback == null) return;
    final selected = <ChatRecurringSuggestion>[];
    for (var i = 0; i < recurring.length; i++) {
      if (!_uncheckedRecurring.contains(i)) selected.add(recurring[i]);
    }
    setState(() => _processing = true);
    try {
      await callback(widget.messageIndex, widget.message.action, selected);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _confirmRollback(AgenticExecutionReceipt receipt) async {
    if (_processing || widget.message.status != ChatActionStatus.applied) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: AppTheme.white,
            title: const Text(
              'Batalkan Perubahan?',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: const Text(
              'Rencana, anggaran, target, dan tagihan rutin yang baru '
              'ditambahkan akan dikembalikan ke kondisi sebelumnya.',
              style: TextStyle(color: AppTheme.slateText, fontSize: 13),
            ),
            actions: [
              TextButton(
                key: const Key('ai_rollback_cancel_button'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              TextButton(
                key: const Key('ai_rollback_confirm_button'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text(
                  'Ya, Batalkan',
                  style: TextStyle(
                    color: AppTheme.redDanger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    final callback = widget.onRollback;
    if (callback == null) return;
    setState(() => _processing = true);
    try {
      await callback(widget.messageIndex, receipt);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.message.action;
    final status = widget.message.status;
    final hydration = AgenticPlanExecutor.hydrateProposal(
      action,
      activePlan: widget.activePlan,
    );
    final draft = _draftFor(action);
    final recurring = hydration.recurringSuggestions;
    final revision = action is ChatProposeRevisionAction ? action : null;
    final plan = action is ChatProposePlanAction ? action : null;
    final isSuperseded = status == ChatActionStatus.superseded;
    final isPending = status == ChatActionStatus.pending;
    final canExecute =
        isPending &&
        !_processing &&
        !(action is ChatProposeRevisionAction &&
            !hydration.activePlanAvailable);

    final body = Container(
      key: const Key('ai_proposal_card'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              isPending
                  ? AppTheme.amberWarning.withValues(alpha: 0.32)
                  : AppTheme.trackNeutral,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(action, status),
          const SizedBox(height: 10),
          Text(
            _summaryFor(action),
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13.5,
              height: 19 / 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (hydration.option.framework != null &&
              !hydration.option.framework!.isEmpty) ...[
            const SizedBox(height: 10),
            _buildFramework(hydration.option.framework!),
          ],
          if (hydration.option.tradeOff.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              key: const Key('ai_proposal_tradeoff'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.amberTint.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.amberWarning.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                hydration.option.tradeOff,
                style: const TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12,
                  height: 17 / 12,
                ),
              ),
            ),
          ],
          if (plan != null && plan.assumptions.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildAssumptions(plan.assumptions),
          ],
          if (revision != null) ...[
            const SizedBox(height: 10),
            _buildRevisionExplanation(revision),
          ],
          const SizedBox(height: 12),
          _buildMetrics(hydration, action),
          if (hydration.diff != null) ...[
            const SizedBox(height: 12),
            _buildDiff(hydration.diff!),
          ],
          if (hydration.option.categoryBudgets.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildCategoryDetails(hydration),
          ],
          if (hydration.customGoal != null) ...[
            const SizedBox(height: 12),
            _buildGoalPreview(hydration),
          ],
          if (recurring.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildRecurring(recurring, isPending),
          ],
          if (isPending) ...[
            const SizedBox(height: 12),
            if (action is ChatProposeRevisionAction &&
                !hydration.activePlanAvailable)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Rencana aktif belum tersedia. Susun rencana baru terlebih dahulu.',
                  style: TextStyle(
                    color: AppTheme.redDanger,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            FilledButton(
              key: const Key('ai_proposal_approve_button'),
              onPressed:
                  canExecute && draft != null
                      ? () => _approve(draft, recurring)
                      : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.deepInk,
                foregroundColor: AppTheme.white,
                minimumSize: const Size.fromHeight(46),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: const StadiumBorder(),
              ),
              child: Text(
                _processing ? 'Menjalankan...' : 'Setujui & Jalankan',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('ai_proposal_manual_button'),
              onPressed:
                  _processing || widget.onAdjustManual == null
                      ? null
                      : () => widget.onAdjustManual!(
                        widget.messageIndex,
                        widget.message.action,
                        hydration,
                      ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.deepInk,
                minimumSize: const Size.fromHeight(44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                side: const BorderSide(color: AppTheme.trackNeutral),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Ubah Manual',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Kurang cocok? Balas langsung di chat untuk menyanggah atau '
              'minta penyesuaian.',
              style: TextStyle(
                color: AppTheme.slateText,
                fontSize: 11.5,
                height: 16 / 11.5,
              ),
            ),
          ],
          if (status == ChatActionStatus.applied &&
              widget.message.executionReceipt != null) ...[
            const SizedBox(height: 12),
            _buildReceipt(widget.message.executionReceipt!),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('ai_proposal_rollback_button'),
              onPressed:
                  _processing
                      ? null
                      : () => _confirmRollback(
                        widget.message.executionReceipt!,
                      ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.redDanger,
                minimumSize: const Size.fromHeight(44),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                side: BorderSide(
                  color: AppTheme.redDanger.withValues(alpha: 0.35),
                ),
                shape: const StadiumBorder(),
              ),
              child: Text(
                _processing ? 'Membatalkan...' : 'Batalkan Perubahan',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
          if (status == ChatActionStatus.rolledBack) ...[
            const SizedBox(height: 12),
            Container(
              key: const Key('ai_proposal_rollback_receipt'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.trackNeutral.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Perubahan sudah dibatalkan.',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (widget.message.executionReceipt?.rollbackNotes
                          .isNotEmpty ??
                      false) ...[
                    const SizedBox(height: 6),
                    for (final note
                        in widget.message.executionReceipt!.rollbackNotes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          note,
                          style: const TextStyle(
                            color: AppTheme.slateText,
                            fontSize: 12,
                            height: 17 / 12,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (isSuperseded) {
      return Opacity(opacity: 0.62, child: body);
    }
    return body;
  }

  String _summaryFor(ChatAction action) {
    if (action is ChatProposePlanAction) return action.summary;
    if (action is ChatProposeRevisionAction) return action.summary;
    return '';
  }

  Widget _buildHeader(ChatAction action, ChatActionStatus status) {
    final title =
        action is ChatProposeRevisionAction
            ? 'Usulan Revisi Rencana'
            : 'Usulan Rencana Keuangan';
    final color = switch (status) {
      ChatActionStatus.pending => AppTheme.amberWarning,
      ChatActionStatus.applied => AppTheme.emeraldPositive,
      ChatActionStatus.rolledBack => AppTheme.slateText,
      ChatActionStatus.superseded => AppTheme.mutedText,
    };
    final fill = switch (status) {
      ChatActionStatus.pending => AppTheme.amberTint,
      ChatActionStatus.applied => AppTheme.emeraldTint,
      ChatActionStatus.rolledBack => AppTheme.trackNeutral,
      ChatActionStatus.superseded => AppTheme.trackNeutral.withValues(alpha: 0.6),
    };
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        Container(
          key: const Key('ai_proposal_status_badge'),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            status.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFramework(PlanFrameworkReference framework) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const Key('ai_proposal_framework_toggle'),
          onTap: () => setState(() => _frameworkExpanded = !_frameworkExpanded),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cobaltTint.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.electricCobalt.withValues(alpha: 0.18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_outlined,
                  size: 14,
                  color: AppTheme.electricCobalt,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    framework.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  _frameworkExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppTheme.slateText,
                ),
              ],
            ),
          ),
        ),
        if (_frameworkExpanded) ...[
          const SizedBox(height: 6),
          Text(
            framework.basis,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            framework.whyItFits,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              height: 17 / 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAssumptions(List<String> assumptions) {
    return Column(
      key: const Key('ai_proposal_assumptions'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Asumsi',
          style: TextStyle(
            color: AppTheme.slateText,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        for (final assumption in assumptions)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child:             Text(
              '• $assumption',
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRevisionExplanation(ChatProposeRevisionAction action) {
    final explanation = action.revisionExplanation;
    return Container(
      key: const Key('ai_proposal_revision_explanation'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.trackNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            explanation.acknowledgedFeedback,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              height: 17 / 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final change in explanation.changesMade) ...[
            const SizedBox(height: 4),
            Text(
              '• $change',
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
          ],
          const SizedBox(height: 5),
          Text(
            explanation.tradeOffImpact,
            style: const TextStyle(
              color: AppTheme.slateText,
              fontSize: 12,
              height: 17 / 12,
            ),
          ),
          if (explanation.constraintNote != null) ...[
            const SizedBox(height: 8),
            Container(
              key: const Key('ai_proposal_constraint_note'),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.amberTint.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                explanation.constraintNote!,
                style: const TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 12,
                  height: 17 / 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetrics(
    AgenticProposalHydration hydration,
    ChatAction action,
  ) {
    final option = hydration.option;
    final target = hydration.customGoal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MetricTile(
          key: const Key('ai_proposal_daily'),
          label: 'Jatah Hari Ini',
          value: '${Formatters.formatRupiah(option.dailyAllowance)}/hari',
        ),
        const SizedBox(height: 6),
        _MetricTile(
          key: const Key('ai_proposal_saving'),
          label: 'Alokasi Tabungan / Bulan',
          value: '${Formatters.formatRupiah(option.savingAmount)}/bulan',
        ),
        if (target != null) ...[
          const SizedBox(height: 6),
          _MetricTile(
            key: const Key('ai_proposal_target_eta'),
            label: 'Estimasi Target Impian',
            value: _etaLabel(option.customGoalEtaMonths),
          ),
        ],
      ],
    );
  }

  Widget _buildDiff(PlannerRevisionDiff diff) {
    final visible =
        diff.categories
            .where((entry) => entry.hasChanged || entry.isLocked)
            .toList(growable: false);
    return Container(
      key: const Key('ai_proposal_diff'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.cobaltTint.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.electricCobalt.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Sebelum vs Sesudah',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Jatah Hari Ini: '
            '${Formatters.formatRupiah(diff.beforeDailyAllowance)} → '
            '${Formatters.formatRupiah(diff.afterDailyAllowance)}',
            key: const Key('ai_proposal_diff_daily'),
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          if (diff.beforeTargetMonths != null ||
              diff.afterTargetMonths != null) ...[
            const SizedBox(height: 4),
            Text(
              'Estimasi Target: ${_etaLabel(diff.beforeTargetMonths)} → '
              '${_etaLabel(diff.afterTargetMonths)}',
              key: const Key('ai_proposal_diff_target'),
              style: const TextStyle(
                color: AppTheme.deepInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
          ],
          if (visible.isNotEmpty) const SizedBox(height: 8),
          for (final item in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Column(
                key: Key('ai_proposal_diff_category_${item.category}'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.category,
                        style: const TextStyle(
                          color: AppTheme.deepInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (item.isLocked)
                        Container(
                          key: Key('ai_proposal_locked_${item.category}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.trackNeutral,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 11,
                                color: AppTheme.slateText,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Terjaga',
                                style: TextStyle(
                                  color: AppTheme.slateText,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${Formatters.formatRupiah(item.beforeAmount)} → '
                        '${Formatters.formatRupiah(item.afterAmount)}',
                        style: const TextStyle(
                          color: AppTheme.slateText,
                          fontSize: 11.5,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      if (item.deltaAmount != 0)
                        Text(
                          '${item.deltaAmount > 0 ? '+' : '-'}'
                          '${Formatters.formatRupiah(item.deltaAmount.abs())}',
                          style: TextStyle(
                            color:
                                item.deltaAmount > 0
                                    ? AppTheme.emeraldPositive
                                    : AppTheme.slateText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryDetails(AgenticProposalHydration hydration) {
    final option = hydration.option;
    final entries = option.categoryBudgets.entries
        .where((entry) => entry.key.trim().isNotEmpty)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const Key('ai_proposal_details_toggle'),
          onTap: () => setState(() => _detailsExpanded = !_detailsExpanded),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Rincian Pos Anggaran',
                    style: TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  _detailsExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppTheme.slateText,
                ),
              ],
            ),
          ),
        ),
        if (_detailsExpanded)
          for (final entry in entries)
            Padding(
              key: Key('ai_proposal_category_${entry.key}'),
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    entry.key,
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    Formatters.formatRupiah(entry.value),
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                  if (option.rationaleForCategory(entry.key) case final why?)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        why,
                        style: const TextStyle(
                          color: AppTheme.slateText,
                          fontSize: 11.5,
                          height: 16 / 11.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _buildGoalPreview(AgenticProposalHydration hydration) {
    final goal = hydration.customGoal!;
    return Container(
      key: const Key('ai_proposal_goal_preview'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.emeraldTint.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.emeraldPositive.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Target Impian',
            style: TextStyle(
              color: AppTheme.slateText,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            goal.name,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Rp 0 / ${Formatters.formatRupiah(goal.targetAmount)}',
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecurring(
    List<ChatRecurringSuggestion> suggestions,
    bool interactive,
  ) {
    return Column(
      key: const Key('ai_proposal_recurring'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tagihan Rutin (opsional)',
          style: TextStyle(
            color: AppTheme.deepInk,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        for (var i = 0; i < suggestions.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                key: Key('ai_recurring_$i'),
                value: !_uncheckedRecurring.contains(i),
                onChanged:
                    interactive
                        ? (checked) {
                          setState(() {
                            if (checked == true) {
                              _uncheckedRecurring.remove(i);
                            } else {
                              _uncheckedRecurring.add(i);
                            }
                          });
                        }
                        : null,
                activeColor: AppTheme.deepInk,
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestions[i].name,
                      style: const TextStyle(
                        color: AppTheme.deepInk,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${Formatters.formatRupiah(suggestions[i].amount)}'
                      '${suggestions[i].billingDay != null ? ' · tgl ${suggestions[i].billingDay}' : ''}',
                      style: const TextStyle(
                        color: AppTheme.slateText,
                        fontSize: 11.5,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildReceipt(AgenticExecutionReceipt receipt) {
    return Container(
      key: const Key('ai_proposal_receipt'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.emeraldTint.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.emeraldPositive.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Hasil Eksekusi',
            style: TextStyle(
              color: AppTheme.deepInk,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          for (final line in receipt.summaryLines)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '• $line',
                style: const TextStyle(
                  color: AppTheme.slateText,
                  fontSize: 11.5,
                  height: 16 / 11.5,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _etaLabel(int? months) {
    if (months == null) return 'Belum tercapai';
    if (months <= 0) return 'Tercapai';
    return '$months bulan';
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.slateText,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.deepInk,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }
}

/// Menyesuaikan gaya kartu agar konsisten dengan bubble AI lain.
Widget aiActionCardSurface({required Widget child, Key? key}) {
  return AiCardSurface(
    key: key,
    fillColor: Colors.white.withValues(alpha: 0.72),
    borderColor: Colors.white.withValues(alpha: 0.88),
    child: child,
  );
}

/// Dipakai untuk memastikan tipe kartu dikenali dari data pesan.
bool aiMessageHasInteractiveCard(AiChatMessage message) {
  final action = message.action;
  if (action == null) return false;
  if (action is ChatAskUserAction) return action.questions.isNotEmpty;
  return action is ChatProposePlanAction || action is ChatProposeRevisionAction;
}
