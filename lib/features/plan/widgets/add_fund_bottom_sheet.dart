import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/utils/numeric_input_controller.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';
import 'package:money_tracker/features/transaction/widgets/numeric_keyboard.dart';

/// Bottom sheet Setor Tabungan bergaya Floating Frosted Glass (Sheet 15).
class AddFundBottomSheet extends StatefulWidget {
  final PlanItem plan;

  const AddFundBottomSheet({super.key, required this.plan});

  @override
  State<AddFundBottomSheet> createState() => _AddFundBottomSheetState();
}

class _AddFundBottomSheetState extends State<AddFundBottomSheet> {
  final _amountController = TextEditingController();
  late final NumericInputController _numericInput;
  bool _isSaving = false;
  final String _submissionIdempotencyKey = const Uuid().v4();

  @override
  void initState() {
    super.initState();
    _numericInput = NumericInputController(controller: _amountController);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _numericInput.dispose();
    super.dispose();
  }

  void _onKeyPressed(String value) => _numericInput.handleKeyPress(value);

  void _onBackspace() => _numericInput.handleBackspace();

  void _cursorLeft() {
    if (_numericInput.cursorPosition > 0) {
      int newPos = _numericInput.cursorPosition - 1;
      final text = _amountController.text;
      if (newPos > 0 && newPos < text.length && text[newPos] == '.') {
        newPos--;
      }
      _amountController.selection = TextSelection.collapsed(offset: newPos);
      _numericInput.cursorPosition = newPos;
      setState(() {});
    }
  }

  void _cursorRight() {
    if (_numericInput.cursorPosition < _amountController.text.length) {
      int newPos = _numericInput.cursorPosition + 1;
      final text = _amountController.text;
      if (newPos < text.length && text[newPos] == '.') {
        newPos++;
      }
      _amountController.selection = TextSelection.collapsed(offset: newPos);
      _numericInput.cursorPosition = newPos;
      setState(() {});
    }
  }

  void _addShortcut(double amount) {
    if (amount <= 0) return;
    setState(() {
      final current = Formatters.parseFormattedNumber(_amountController.text);
      final newAmount = current + amount;
      _amountController.text = Formatters.formatNumberInput(
        newAmount.toInt().toString(),
      );
      _numericInput.updateCursorPosition();
    });
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    var completed = false;
    try {
      completed = await _performSubmit();
      if (completed && mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mapTransactionError(error))));
      }
    } finally {
      if (!completed && mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _performSubmit() async {
    final amount = Formatters.parseFormattedNumber(_amountController.text);
    final amountError = MoneyAmountValidator.validatePositive(amount);
    if (amountError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(amountError)));
      return false;
    }

    final planProvider = Provider.of<PlanProvider>(context, listen: false);
    final expenseProvider = Provider.of<ExpenseProvider>(
      context,
      listen: false,
    );

    try {
      await planProvider.depositToPlan(
        widget.plan.id,
        amount,
        expenseProvider: expenseProvider,
        idempotencyKey: _submissionIdempotencyKey,
      );
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mapTransactionError(error))));
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = (widget.plan.targetAmount - widget.plan.currentAmount)
        .clamp(0.0, double.infinity);
    final compact = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return AppGlassSheet(
      maxHeightFraction: 0.88,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: Text(
                'Setor · ${widget.plan.title}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepInk,
                ),
              ),
              trailing: Text(
                remaining > 0
                    ? 'Kurang ${compact.format(remaining)}'
                    : 'Tercapai',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      remaining > 0
                          ? AppTheme.slateText
                          : AppTheme.emeraldPositive,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _amountController,
              builder: (context, value, _) {
                final text = value.text.isEmpty ? '0' : value.text;
                return SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Rp $text',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.9,
                        color:
                            value.text.isEmpty
                                ? AppTheme.mutedText
                                : AppTheme.deepInk,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _buildShortcutBtn(50000, '+50rb'),
                  _buildShortcutBtn(100000, '+100rb'),
                  _buildShortcutBtn(250000, '+250rb'),
                  _buildShortcutBtn(500000, '+500rb'),
                  if (remaining > 0) _buildShortcutBtn(remaining, 'Lunasi'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppGlassSheet.hairlineDivider(),
            SizedBox(
              height: 214,
              child: NumericKeyboard(
                showToolbar: false,
                transparentBackground: true,
                onKeyPressed: _onKeyPressed,
                onBackspace: _onBackspace,
                onSubmit: _submit,
                onCursorLeft: _cursorLeft,
                onCursorRight: _cursorRight,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.electricCobalt,
                  foregroundColor: AppTheme.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text(
                  _isSaving ? 'Menyimpan...' : 'Setor Sekarang',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShortcutBtn(double amount, String label) {
    if (amount <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () => _addShortcut(amount),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: AppTheme.deepInk,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              fontFeatures: AppTheme.tabularFigures,
            ),
          ),
        ),
      ),
    );
  }
}
