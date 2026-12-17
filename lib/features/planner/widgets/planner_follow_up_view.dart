import 'package:flutter/material.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/planner_text_sanitizer.dart';

import 'planner_ui_parts.dart';

/// Tahap 2: Sesi pendalaman dinamis AI (multi-tipe: single, multiple, text).
class PlannerFollowUpView extends StatefulWidget {
  const PlannerFollowUpView({
    super.key,
    required this.questions,
    this.initialAnswers = const <PlannerFollowUpAnswer>[],
    required this.isSubmitting,
    required this.onSubmit,
  });

  final List<PlannerFollowUpQuestion> questions;
  final List<PlannerFollowUpAnswer> initialAnswers;
  final bool isSubmitting;
  final ValueChanged<List<PlannerFollowUpAnswer>> onSubmit;

  @override
  State<PlannerFollowUpView> createState() => _PlannerFollowUpViewState();
}

class _PlannerFollowUpViewState extends State<PlannerFollowUpView> {
  final Map<String, String?> _selectedSingle = <String, String?>{};
  final Map<String, List<String>> _selectedMultiple = <String, List<String>>{};
  final Map<String, bool> _otherActive = <String, bool>{};
  final Map<String, String?> _feedback = <String, String?>{};
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  String? _submitError;

  @override
  void initState() {
    super.initState();
    for (final q in widget.questions) {
      final prev =
          widget.initialAnswers
              .where((a) => a.questionId == q.id)
              .firstOrNull;
      final previousText = prev?.freeText ?? '';
      _controllers[q.id] = TextEditingController(text: previousText);
      final prevSelected = prev?.effectiveSelectedOptions ?? const <String>[];
      if (q.isMultipleChoice) {
        _selectedMultiple[q.id] =
            prevSelected
                .where((option) => q.options.contains(option))
                .toList(growable: false);
        _selectedSingle[q.id] = null;
      } else if (q.isChoice) {
        final first =
            prevSelected.isNotEmpty && q.options.contains(prevSelected.first)
                ? prevSelected.first
                : null;
        _selectedSingle[q.id] = first;
        _selectedMultiple[q.id] = <String>[];
      } else {
        _selectedSingle[q.id] = null;
        _selectedMultiple[q.id] = <String>[];
      }
      _otherActive[q.id] =
          q.isChoice && q.allowOther && previousText.trim().isNotEmpty;
      _feedback[q.id] = null;
    }
  }

  @override
  void didUpdateWidget(covariant PlannerFollowUpView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.questions.length != widget.questions.length ||
        oldWidget.questions.asMap().entries.any((entry) {
          if (entry.key >= widget.questions.length) return true;
          final next = widget.questions[entry.key];
          return entry.value.id != next.id ||
              entry.value.type != next.type ||
              entry.value.question != next.question ||
              entry.value.options.join('|') != next.options.join('|');
        });
    if (!changed) return;
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    _selectedSingle.clear();
    _selectedMultiple.clear();
    _otherActive.clear();
    _feedback.clear();
    _submitError = null;
    for (final q in widget.questions) {
      final prev =
          widget.initialAnswers
              .where((a) => a.questionId == q.id)
              .firstOrNull;
      final previousText = prev?.freeText ?? '';
      _controllers[q.id] = TextEditingController(text: previousText);
      final prevSelected = prev?.effectiveSelectedOptions ?? const <String>[];
      if (q.isMultipleChoice) {
        _selectedMultiple[q.id] =
            prevSelected
                .where((option) => q.options.contains(option))
                .toList(growable: false);
        _selectedSingle[q.id] = null;
      } else if (q.isChoice) {
        final first =
            prevSelected.isNotEmpty && q.options.contains(prevSelected.first)
                ? prevSelected.first
                : null;
        _selectedSingle[q.id] = first;
        _selectedMultiple[q.id] = <String>[];
      } else {
        _selectedSingle[q.id] = null;
        _selectedMultiple[q.id] = <String>[];
      }
      _otherActive[q.id] =
          q.isChoice && q.allowOther && previousText.trim().isNotEmpty;
      _feedback[q.id] = null;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _hasAnswer(PlannerFollowUpQuestion q) {
    if (q.isTextType) {
      return (_controllers[q.id]?.text ?? '').trim().isNotEmpty;
    }
    if (q.isMultipleChoice) {
      if ((_selectedMultiple[q.id] ?? const <String>[]).isNotEmpty) return true;
    } else if ((_selectedSingle[q.id] ?? '').trim().isNotEmpty) {
      return true;
    }
    return q.allowOther &&
        (_otherActive[q.id] == true) &&
        (_controllers[q.id]?.text ?? '').trim().isNotEmpty;
  }

  int get _answeredCount =>
      widget.questions.where(_hasAnswer).length;

  void _selectOption(PlannerFollowUpQuestion q, String option) {
    if (q.isMultipleChoice) {
      final maxSelect = q.maxSelect.clamp(2, 5);
      final current = List<String>.from(
        _selectedMultiple[q.id] ?? const <String>[],
      );
      if (current.contains(option)) {
        current.remove(option);
        setState(() {
          _selectedMultiple[q.id] = current;
          _feedback[q.id] = null;
          _submitError = null;
        });
        return;
      }
      if (current.length >= maxSelect) {
        setState(() {
          _feedback[q.id] = 'Maksimal $maxSelect pilihan';
        });
        return;
      }
      current.add(option);
      setState(() {
        _selectedMultiple[q.id] = current;
        _feedback[q.id] = null;
        _submitError = null;
      });
      return;
    }

    setState(() {
      _selectedSingle[q.id] = _selectedSingle[q.id] == option ? null : option;
      if (_selectedSingle[q.id] != null) {
        _otherActive[q.id] = false;
      }
      _feedback[q.id] = null;
      _submitError = null;
    });
  }

  void _toggleOther(PlannerFollowUpQuestion q) {
    setState(() {
      final active = !(_otherActive[q.id] ?? false);
      _otherActive[q.id] = active;
      if (active && !q.isMultipleChoice) {
        _selectedSingle[q.id] = null;
      }
      _feedback[q.id] = null;
      _submitError = null;
    });
  }

  void _handleSubmit() {
    final unanswered = widget.questions.where((q) => !_hasAnswer(q)).toList();
    if (unanswered.isNotEmpty) {
      setState(() {
        _submitError = 'Jawab semua pertanyaan terlebih dahulu ya.';
      });
      return;
    }
    setState(() => _submitError = null);

    final answers = widget.questions.map((q) {
      final rawText = (_controllers[q.id]?.text ?? '').trim();
      final text = PlannerTextSanitizer.sanitize(rawText, maxLength: 200);
      if (q.isTextType) {
        return PlannerFollowUpAnswer(
          questionId: q.id,
          question: q.question,
          freeText: text,
        );
      }
      final selected =
          q.isMultipleChoice
              ? List<String>.from(
                _selectedMultiple[q.id] ?? const <String>[],
              ).where((e) => q.options.contains(e)).toList(growable: false)
              : <String>[
                if ((_selectedSingle[q.id] ?? '').trim().isNotEmpty)
                  _selectedSingle[q.id]!.trim(),
              ];
      final otherText =
          q.allowOther && (_otherActive[q.id] == true) ? text : '';
      return PlannerFollowUpAnswer(
        questionId: q.id,
        question: q.question,
        selectedOption: selected.length == 1 ? selected.first : null,
        selectedOptions: selected,
        freeText: otherText,
      );
    }).toList(growable: false);

    widget.onSubmit(answers);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.questions.length;
    final answered = _answeredCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Pendalaman Singkat AI',
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color:
                    answered == total && total > 0
                        ? AppTheme.emeraldTint
                        : AppTheme.cobaltTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Terjawab $answered/$total',
                style: TextStyle(
                  color:
                      answered == total && total > 0
                          ? AppTheme.emeraldPositive
                          : AppTheme.electricCobalt,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Jawab singkat agar strategi dan jatah harian lebih pas dengan kondisimu.',
          style: TextStyle(
            color: AppTheme.slateText,
            fontSize: 12.5,
            height: 18 / 12.5,
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < widget.questions.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _QuestionCard(
            index: i + 1,
            question: widget.questions[i],
            selectedSingle: _selectedSingle[widget.questions[i].id],
            selectedMultiple:
                _selectedMultiple[widget.questions[i].id] ?? const <String>[],
            otherActive: _otherActive[widget.questions[i].id] ?? false,
            controller: _controllers[widget.questions[i].id]!,
            feedback: _feedback[widget.questions[i].id],
            onSelectOption: (opt) =>
                _selectOption(widget.questions[i], opt),
            onToggleOther: () => _toggleOther(widget.questions[i]),
            onChanged: () => setState(() {
              _feedback[widget.questions[i].id] = null;
              _submitError = null;
            }),
          ),
        ],
        if (_submitError != null) ...[
          const SizedBox(height: 12),
          Text(
            _submitError!,
            key: const Key('planner_followup_validation_error'),
            style: const TextStyle(
              color: AppTheme.redDanger,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('planner_generate_personal_button'),
          onPressed: widget.isSubmitting ? null : _handleSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.electricCobalt,
            foregroundColor: AppTheme.white,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
          ),
          child:
              widget.isSubmitting
                  ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.white,
                    ),
                  )
                  : const Text(
                    'Buat Rencana Personal',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.question,
    required this.selectedSingle,
    required this.selectedMultiple,
    required this.otherActive,
    required this.controller,
    required this.feedback,
    required this.onSelectOption,
    required this.onToggleOther,
    required this.onChanged,
  });

  final int index;
  final PlannerFollowUpQuestion question;
  final String? selectedSingle;
  final List<String> selectedMultiple;
  final bool otherActive;
  final TextEditingController controller;
  final String? feedback;
  final ValueChanged<String> onSelectOption;
  final VoidCallback onToggleOther;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final badge = index.toString().padLeft(2, '0');
    final helper = question.helperText ?? question.hint;
    final maxSelect = question.maxSelect.clamp(2, 5);
    final showTextField =
        question.isTextType || (question.allowOther && otherActive);
    final fieldKey =
        question.isTextType
            ? Key('planner_text_field_${question.id}')
            : Key('planner_other_field_${question.id}');

    return GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.cobaltTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: AppTheme.electricCobalt,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  question.question,
                  style: const TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 20 / 14,
                  ),
                ),
              ),
              if (question.isMultipleChoice) ...[
                const SizedBox(width: 8),
                Container(
                  key: Key('planner_multi_progress_${question.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.scaffoldBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppTheme.trackNeutral),
                  ),
                  child: Text(
                    '${selectedMultiple.length} / $maxSelect',
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (helper != null && helper.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              helper,
              key: Key('planner_helper_${question.id}'),
              style: const TextStyle(
                color: AppTheme.slateText,
                fontSize: 12,
                height: 17 / 12,
              ),
            ),
          ],
          if (question.options.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in question.options)
                  PlannerSelectPill(
                    key: Key('planner_option_${question.id}_$opt'),
                    label: opt,
                    selected:
                        question.isMultipleChoice
                            ? selectedMultiple.contains(opt)
                            : selectedSingle == opt,
                    onTap: () => onSelectOption(opt),
                  ),
                if (question.allowOther)
                  PlannerSelectPill(
                    key: Key('planner_other_chip_${question.id}'),
                    label: 'Lainnya...',
                    selected: otherActive,
                    onTap: onToggleOther,
                  ),
              ],
            ),
          ],
          if (feedback != null && feedback!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              feedback!,
              key: Key('planner_feedback_${question.id}'),
              style: const TextStyle(
                color: AppTheme.redDanger,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (showTextField) ...[
            const SizedBox(height: 12),
            TextField(
              key: fieldKey,
              controller: controller,
              onChanged: (_) => onChanged(),
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(fontSize: 13.5, color: AppTheme.deepInk),
              decoration: InputDecoration(
                hintText:
                    question.isTextType
                        ? (helper ?? 'Tulis jawabanmu di sini')
                        : 'Tulis jawaban lainnya...',
                filled: true,
                fillColor: AppTheme.white.withValues(alpha: 0.85),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
