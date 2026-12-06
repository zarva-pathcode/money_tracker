import 'package:flutter/material.dart';
import 'package:money_tracker/models/subscription.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';

class SubscriptionCandidateSheet extends StatefulWidget {
  final List<SubscriptionCandidate> candidates;
  final Future<void> Function(SubscriptionCandidate) onConfirm;
  final Future<void> Function(String key) onIgnore;

  const SubscriptionCandidateSheet({
    super.key,
    required this.candidates,
    required this.onConfirm,
    required this.onIgnore,
  });

  @override
  State<SubscriptionCandidateSheet> createState() =>
      _SubscriptionCandidateSheetState();
}

class _SubscriptionCandidateSheetState
    extends State<SubscriptionCandidateSheet> {
  late final List<SubscriptionCandidate> _items;

  @override
  void initState() {
    super.initState();
    _items = List<SubscriptionCandidate>.from(widget.candidates);
  }

  Future<void> _ignore(SubscriptionCandidate candidate) async {
    await widget.onIgnore(candidate.key);
    if (!mounted) return;
    setState(() => _items.removeWhere((item) => item.key == candidate.key));
    if (_items.isEmpty) Navigator.of(context).pop();
  }

  void _confirm(SubscriptionCandidate candidate) {
    Navigator.of(context).pop();
    widget.onConfirm(candidate);
  }

  @override
  Widget build(BuildContext context) {
    return AppGlassSheet(
      maxHeightFraction: 0.9,
      child:
          _items.isEmpty
              ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  'Tidak ada kandidat langganan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.slateText),
                ),
              )
              : ListView.separated(
                shrinkWrap: true,
                itemCount: _items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kandidat Langganan',
                          style: TextStyle(
                            color: AppTheme.deepInk,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pola transaksi ini terlihat berulang. Konfirmasi jika memang langganan.',
                          style: TextStyle(
                            color: AppTheme.slateText,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    );
                  }
                  final candidate = _items[index - 1];
                  return _CandidateCard(
                    candidate: candidate,
                    onConfirm: () => _confirm(candidate),
                    onIgnore: () => _ignore(candidate),
                  );
                },
              ),
    );
  }
}

class _CandidateCard extends StatelessWidget {
  final SubscriptionCandidate candidate;
  final VoidCallback onConfirm;
  final VoidCallback onIgnore;

  const _CandidateCard({
    required this.candidate,
    required this.onConfirm,
    required this.onIgnore,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            candidate.title,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${candidate.occurrences}× · ${candidate.category} · '
            '${Formatters.formatDate(candidate.suggestedDueDate)}',
            style: const TextStyle(color: AppTheme.slateText, fontSize: 11.5),
          ),
          const SizedBox(height: 6),
          Text(
            Formatters.formatCurrency(candidate.amount),
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
          if (candidate.hasAmountVariation) ...[
            const SizedBox(height: 4),
            const Text(
              'Nominal bervariasi; periksa sebelum menyimpan.',
              style: TextStyle(color: AppTheme.amberWarning, fontSize: 11),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                key: Key('subscription_candidate_ignore_${candidate.key}'),
                onPressed: onIgnore,
                child: const Text('Abaikan'),
              ),
              ElevatedButton(
                key: Key('subscription_candidate_confirm_${candidate.key}'),
                onPressed: onConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.deepInk,
                  foregroundColor: AppTheme.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text('Konfirmasi'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
