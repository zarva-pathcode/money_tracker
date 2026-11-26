import 'package:flutter/material.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';

/// Kartu hero input nominal bergaya Glass (60-30-10 Electric Cobalt).
class AmountHeroInput extends StatelessWidget {
  final TextEditingController controller;
  final String transactionType;
  final VoidCallback onTapAmount;
  final VoidCallback onClear;
  final ValueChanged<int> onQuickAdd;

  const AmountHeroInput({
    super.key,
    required this.controller,
    required this.transactionType,
    required this.onTapAmount,
    required this.onClear,
    required this.onQuickAdd,
  });

  static const _quickValues = <int>[10000, 20000, 50000, 100000];
  static const _quickLabels = <String>['+10rb', '+20rb', '+50rb', '+100rb'];

  @override
  Widget build(BuildContext context) {
    final isExpense = transactionType == 'expense';
    final amountColor =
        isExpense ? AppTheme.deepInk : AppTheme.emeraldPositive;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nominal',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onTapAmount,
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      final text = value.text.isEmpty ? '0' : value.text;
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Rp $text',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: amountColor,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final hasValue =
                      Formatters.parseFormattedNumber(value.text) > 0;
                  if (!hasValue) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: InkWell(
                      onTap: onClear,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppTheme.scaffoldBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: AppTheme.slateText,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(_quickValues.length, (index) {
              final isFirst = index == 0;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == _quickValues.length - 1 ? 0 : 8,
                  ),
                  child: InkWell(
                    onTap: () => onQuickAdd(_quickValues[index]),
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: isFirst
                            ? AppTheme.cobaltTint
                            : AppTheme.scaffoldBg,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isFirst
                              ? AppTheme.electricCobalt.withValues(alpha: 0.25)
                              : AppTheme.trackNeutral,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _quickLabels[index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isFirst
                              ? AppTheme.electricCobalt
                              : AppTheme.deepInk,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
