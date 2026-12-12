import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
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
  final VoidCallback? onToggleType;

  const AmountHeroInput({
    super.key,
    required this.controller,
    required this.transactionType,
    required this.onTapAmount,
    required this.onClear,
    required this.onQuickAdd,
    this.onToggleType,
  });

  static const _quickValues = <int>[10000, 20000, 50000, 100000];
  static const _quickLabels = <String>['+10rb', '+20rb', '+50rb', '+100rb'];

  @override
  Widget build(BuildContext context) {
    final isExpense = transactionType == 'expense';
    final amountColor = isExpense ? AppTheme.deepInk : AppTheme.emeraldPositive;

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      borderRadius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Nominal',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
                  ),
                ),
              ),
              if (onToggleType != null) ...[
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Ganti mode transaksi',
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onToggleType!();
                    },
                    borderRadius: BorderRadius.circular(13),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color:
                            isExpense
                                ? AppTheme.scaffoldBg
                                : AppTheme.emeraldPositive.withValues(
                                  alpha: 0.12,
                                ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color:
                              isExpense
                                  ? AppTheme.trackNeutral.withValues(alpha: 0.7)
                                  : AppTheme.emeraldPositive.withValues(
                                    alpha: 0.25,
                                  ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isExpense ? 'Pengeluaran' : 'Pemasukan',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color:
                                  isExpense
                                      ? AppTheme.deepInk
                                      : AppTheme.emeraldPositive,
                            ),
                          ),
                          const SizedBox(width: 5),
                          HugeIcon(
                            icon:
                                HugeIcons
                                    .strokeRoundedArrowDataTransferHorizontal,
                            size: 13,
                            strokeWidth: 1.9,
                            color:
                                isExpense
                                    ? AppTheme.slateText
                                    : AppTheme.emeraldPositive,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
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
                            height: 1.15,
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
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          color: AppTheme.scaffoldBg,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            size: 13,
                            strokeWidth: 2.0,
                            color: AppTheme.slateText,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color:
                            isFirst ? AppTheme.cobaltTint : AppTheme.scaffoldBg,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color:
                              isFirst
                                  ? AppTheme.electricCobalt.withValues(
                                    alpha: 0.25,
                                  )
                                  : AppTheme.trackNeutral,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _quickLabels[index],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color:
                                isFirst
                                    ? AppTheme.electricCobalt
                                    : AppTheme.deepInk,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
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
