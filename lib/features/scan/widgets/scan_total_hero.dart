import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/utils/rupiah_input_formatter.dart';
import 'package:money_tracker/utils/rupiah_input_parser.dart';
import '../widgets/scan_confidence_badge.dart';

/// Kartu hero total belanja: nominal besar (editable inline) +
/// badge confidence + kartu merchant yang jadi catatan otomatis.
///
/// Mode edit dikelola internal; hasil edit dilaporkan via [onAmountEdited].
class ScanTotalHero extends StatefulWidget {
  final double? detectedTotal;
  final String? merchant;
  final bool hasError;
  final bool hasText;
  final ValueChanged<double> onAmountEdited;

  const ScanTotalHero({
    super.key,
    required this.detectedTotal,
    required this.merchant,
    required this.hasError,
    required this.hasText,
    required this.onAmountEdited,
  });

  @override
  State<ScanTotalHero> createState() => _ScanTotalHeroState();
}

class _ScanTotalHeroState extends State<ScanTotalHero> {
  final _amountController = TextEditingController();
  bool _editingAmount = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _startEditing() {
    _amountController.text = Formatters.formatNumberInput(
      widget.detectedTotal!.round().toString(),
    );
    setState(() => _editingAmount = true);
  }

  void _confirmEditing() {
    final val = RupiahInputParser.parse(_amountController.text);
    final error =
        val == null
            ? MoneyAmountValidator.invalidMessage
            : MoneyAmountValidator.validatePositive(val);
    if (error == null) {
      widget.onAmountEdited(val!);
      setState(() => _editingAmount = false);
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return GlassCard(
          padding: const EdgeInsets.all(20),
          borderRadius: 24,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total Belanja',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 150),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: ScanConfidenceBadge(
                        hasError: widget.hasError,
                        hasTotal: widget.detectedTotal != null,
                        hasText: widget.hasText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (_editingAmount) ...[
                    Expanded(
                      child: TextField(
                        controller: _amountController,
                        autofocus: true,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: AppTheme.electricCobalt,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: const [RupiahInputFormatter()],
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _confirmEditing,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: const BoxDecoration(
                          color: AppTheme.emeraldTint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppTheme.emeraldPositive,
                          size: 20,
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          widget.detectedTotal != null
                              ? currency.format(widget.detectedTotal)
                              : 'Rp 0',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color:
                                widget.detectedTotal != null
                                    ? AppTheme.deepInk
                                    : AppTheme.redDanger,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                    if (widget.detectedTotal != null)
                      InkWell(
                        onTap: _startEditing,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            color: AppTheme.scaffoldBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            color: AppTheme.slateText,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
              // Nama toko terdeteksi (jadi catatan otomatis)
              if (widget.merchant != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.scaffoldBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.trackNeutral),
                  ),
                  child: Row(
                    children: [
                      const FaIcon(
                        FontAwesomeIcons.store,
                        size: 14,
                        color: AppTheme.slateText,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Toko terdeteksi',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppTheme.mutedText,
                              ),
                            ),
                            Text(
                              widget.merchant!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.deepInk,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 120),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.emeraldTint,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Jadi catatan',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.emeraldPositive,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        )
        .animate()
        .fadeIn(delay: 80.ms, duration: 350.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.1,
          end: 0,
          delay: 80.ms,
          duration: 350.ms,
          curve: Curves.easeOutQuad,
        );
  }
}
