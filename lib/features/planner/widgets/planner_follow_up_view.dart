import 'package:flutter/material.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';

import 'planner_ui_parts.dart';

/// Tahap 2: Sesi pendalaman dinamis AI (2-3 pertanyaan dalam 1 layar bersih).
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
  final Map<String, String?> _selected = <String, String?>{};
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    for (final q in widget.questions) {
      final prev =
          widget.initialAnswers
              .where((a) => a.questionId == q.id)
              .firstOrNull;
      _selected[q.id] = prev?.selectedOption;
      _controllers[q.id] = TextEditingController(text: prev?.freeText ?? '');
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get _answeredCount {
    var count = 0;
    for (final q in widget.questions) {
      final hasOption = _selected[q.id] != null;
      final hasText = (_controllers[q.id]?.text ?? '').trim().isNotEmpty;
      if (hasOption || hasText) count++;
    }
    return count;
  }

  void _handleSubmit() {
    final answers = widget.questions
        .map(
          (q) => PlannerFollowUpAnswer(
            questionId: q.id,
            question: q.question,
            selectedOption: _selected[q.id],
            freeText: (_controllers[q.id]?.text ?? '').trim(),
          ),
        )
        .toList(growable: false);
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
            selectedOption: _selected[widget.questions[i].id],
            controller: _controllers[widget.questions[i].id]!,
            onChanged: () => setState(() {}),
            onSelectOption: (opt) {
              setState(() {
                final qId = widget.questions[i].id;
                _selected[qId] = _selected[qId] == opt ? null : opt;
              });
            },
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
    required this.selectedOption,
    required this.controller,
    required this.onSelectOption,
    required this.onChanged,
  });

  final int index;
  final PlannerFollowUpQuestion question;
  final String? selectedOption;
  final TextEditingController controller;
  final ValueChanged<String> onSelectOption;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final badge = index.toString().padLeft(2, '0');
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
            ],
          ),
          if (question.options.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in question.options)
                  PlannerSelectPill(
                    label: opt,
                    selected: selectedOption == opt,
                    onTap: () => onSelectOption(opt),
                  ),
              ],
            ),
          ],
          if (question.allowFreeText) ...[
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              onChanged: (_) => onChanged(),
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(fontSize: 13.5, color: AppTheme.deepInk),
              decoration: InputDecoration(
                hintText: question.hint ?? 'Tambahkan catatan singkat (opsional)',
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
