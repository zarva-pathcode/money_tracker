import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/models/budget_item.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/services/budget_exceptions.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/budget_error_mapper.dart';
import 'package:money_tracker/utils/budget_granularity_converter.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/features/transaction/widgets/numeric_keyboard.dart';

/// Bottom sheet Atur Batas Anggaran bergaya Floating Frosted Glass (Sheet 16).
class AddBudgetBottomSheet extends StatefulWidget {
  final BudgetItem? budgetToEdit;

  const AddBudgetBottomSheet({super.key, this.budgetToEdit});

  @override
  State<AddBudgetBottomSheet> createState() => _AddBudgetBottomSheetState();
}

class _AddBudgetBottomSheetState extends State<AddBudgetBottomSheet> {
  final TextEditingController _amountController = TextEditingController();

  String? _selectedCategory;
  double _threshold = 80.0;
  String _granularity = 'monthly'; // 'daily', 'weekly', 'monthly'
  int _cursorPosition = 0;
  bool _showCustomKeyboard = false;
  bool _isSaving = false;
  final String _submissionIdempotencyKey = const Uuid().v4();

  double? _initialDisplayAmount;
  BudgetGranularity? _initialGranularity;

  final List<String> _expenseCategories = Constants.expenseCategories;

  @override
  void initState() {
    super.initState();
    final editing = widget.budgetToEdit;
    if (editing != null) {
      _selectedCategory = editing.category;
      _threshold = editing.threshold;
      _granularity = editing.granularity;
      final displayAmount = BudgetGranularityConverter.fromMonthlyLimit(
        editing.limitAmount,
        BudgetGranularity.parse(_granularity),
      );
      _initialDisplayAmount = displayAmount;
      _initialGranularity = BudgetGranularity.parse(_granularity);
      _amountController.text = Formatters.formatNumberInput(
        displayAmount.toInt().toString(),
      );
    } else {
      _amountController.text = '';
      _selectedCategory =
          _expenseCategories.isNotEmpty ? _expenseCategories.first : null;
      _showCustomKeyboard = true;
    }
    _cursorPosition = _amountController.text.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SystemChannels.textInput.invokeMethod('TextInput.hide');
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _onKeyPressed(String value) {
    final String formattedText = _amountController.text;
    final String currentText = formattedText.replaceAll('.', '');

    int unformattedCursor = currentText.length;
    if (_cursorPosition >= 0 && _cursorPosition <= formattedText.length) {
      unformattedCursor =
          formattedText
              .substring(0, _cursorPosition)
              .replaceAll('.', '')
              .length;
    }

    if (value == '.000') {
      if (currentText.isEmpty) {
        _updateTextField('000', 3);
      } else {
        if (currentText.length + 3 > 15) return;
        final newText =
            '${currentText.substring(0, unformattedCursor)}000'
            '${currentText.substring(unformattedCursor)}';
        _updateTextField(newText, unformattedCursor + 3);
      }
    } else {
      if (currentText.length + 1 > 15) return;
      final newText =
          '${currentText.substring(0, unformattedCursor)}$value'
          '${currentText.substring(unformattedCursor)}';
      _updateTextField(newText, unformattedCursor + 1);
    }
  }

  void _onBackspace() {
    final String formattedText = _amountController.text;
    final String currentText = formattedText.replaceAll('.', '');

    int unformattedCursor = currentText.length;
    if (_cursorPosition >= 0 && _cursorPosition <= formattedText.length) {
      unformattedCursor =
          formattedText
              .substring(0, _cursorPosition)
              .replaceAll('.', '')
              .length;
    }

    if (unformattedCursor > 0) {
      final newText =
          currentText.substring(0, unformattedCursor - 1) +
          currentText.substring(unformattedCursor);
      _updateTextField(newText, unformattedCursor - 1);
    }
  }

  void _updateTextField(String newText, int newCursorPosition) {
    final formattedText = Formatters.formatNumberInput(newText);
    final textBeforeCursor = newText.substring(0, newCursorPosition);
    final formattedBeforeCursor = Formatters.formatNumberInput(
      textBeforeCursor,
    );
    final adjustedCursor = formattedBeforeCursor.length;

    _amountController.text = formattedText;
    _amountController.selection = TextSelection.collapsed(
      offset: adjustedCursor,
    );
    setState(() {
      _cursorPosition = adjustedCursor;
    });
  }

  void _cursorLeft() {
    if (_cursorPosition > 0) {
      int newPos = _cursorPosition - 1;
      final text = _amountController.text;
      if (newPos > 0 && newPos < text.length && text[newPos] == '.') {
        newPos--;
      }
      setState(() {
        _amountController.selection = TextSelection.collapsed(offset: newPos);
        _cursorPosition = newPos;
      });
    }
  }

  void _cursorRight() {
    if (_cursorPosition < _amountController.text.length) {
      int newPos = _cursorPosition + 1;
      final text = _amountController.text;
      if (newPos < text.length && text[newPos] == '.') {
        newPos++;
      }
      setState(() {
        _amountController.selection = TextSelection.collapsed(offset: newPos);
        _cursorPosition = newPos;
      });
    }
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
        ).showSnackBar(SnackBar(content: Text(mapBudgetError(error))));
      }
    } finally {
      if (!completed && mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _performSubmit() async {
    final rawInput = Formatters.parseFormattedNumber(_amountController.text);
    final selectedCat = _selectedCategory;
    if (rawInput <= 0 || selectedCat == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kategori dan atur jumlah nominal lebih dari 0'),
        ),
      );
      return false;
    }
    final amountError = MoneyAmountValidator.validatePositive(rawInput);
    if (amountError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(amountError)));
      return false;
    }

    final editing = widget.budgetToEdit;
    final granularity = BudgetGranularity.parse(_granularity);
    final finalLimit = BudgetGranularityConverter.resolveMonthlyLimit(
      inputAmount: rawInput,
      granularity: granularity,
      originalMonthlyLimit: editing?.limitAmount,
      originalDisplayAmount: _initialDisplayAmount,
      originalGranularity: _initialGranularity,
    );

    final budgetProvider = Provider.of<BudgetProvider>(context, listen: false);
    if (editing == null) {
      final selectedKey = BudgetProvider.normalizeCategory(selectedCat);
      final duplicate = budgetProvider.budgets.any(
        (budget) =>
            BudgetProvider.normalizeCategory(budget.category) == selectedKey,
      );
      if (duplicate) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              mapBudgetError(DuplicateBudgetCategoryException(selectedCat)),
            ),
          ),
        );
        return false;
      }
    }
    if (editing != null) {
      await budgetProvider.updateBudget(
        BudgetItem(
          id: editing.id,
          category: selectedCat,
          limitAmount: finalLimit,
          threshold: _threshold,
          granularity: _granularity,
        ),
      );
    } else {
      await budgetProvider.addBudget(
        BudgetItem(
          id: _submissionIdempotencyKey,
          category: selectedCat,
          limitAmount: finalLimit,
          threshold: _threshold,
          granularity: _granularity,
        ),
      );
    }
    return true;
  }

  Widget _buildGranularityTab(String value, String label) {
    final isSelected = _granularity == value;
    return GestureDetector(
      onTap: () => setState(() => _granularity = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.deepInk : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? AppTheme.white : AppTheme.slateText,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rawInput = Formatters.parseFormattedNumber(_amountController.text);
    final granularity = BudgetGranularity.parse(_granularity);
    final monthlyPreview = BudgetGranularityConverter.toMonthlyLimit(
      rawInput,
      granularity,
    );
    String previewText = '';
    if (rawInput > 0) {
      if (granularity != BudgetGranularity.monthly) {
        previewText =
            'Setara batas ${Formatters.formatRupiah(monthlyPreview)} / bulan';
      } else {
        previewText =
            'Setara jatah ${Formatters.formatRupiah(BudgetGranularityConverter.fromMonthlyLimit(monthlyPreview, BudgetGranularity.daily))} / hari';
      }
    }

    final budgetProvider = context.watch<BudgetProvider>();
    final editing = widget.budgetToEdit;
    final budgetedCategories =
        editing == null
            ? budgetProvider.budgets
                .map((b) => BudgetProvider.normalizeCategory(b.category))
                .toSet()
            : <String>{};
    final availableCategories = _expenseCategories
        .where(
          (category) =>
              !budgetedCategories.contains(
                BudgetProvider.normalizeCategory(category),
              ),
        )
        .toList(growable: false);

    return AppGlassSheet(
      maxHeightFraction: 0.90,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppGlassSheet.headerRow(
              title: Text(
                widget.budgetToEdit != null ? 'Edit Anggaran' : 'Atur Anggaran',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.deepInk,
                ),
              ),
              trailing: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildGranularityTab('daily', 'Harian'),
                    _buildGranularityTab('weekly', 'Minggu'),
                    _buildGranularityTab('monthly', 'Bulanan'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (availableCategories.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Semua kategori sudah memiliki anggaran. Edit anggaran yang ada.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slateText,
                  ),
                ),
              )
            else
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: availableCategories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cName = availableCategories[index];
                    final isSelected = _selectedCategory == cName;
                    return InkWell(
                      onTap: () => setState(() => _selectedCategory = cName),
                      borderRadius: BorderRadius.circular(17),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? AppTheme.electricCobalt.withValues(
                                    alpha: 0.14,
                                  )
                                  : Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            color:
                                isSelected
                                    ? AppTheme.electricCobalt
                                    : AppTheme.deepInk,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            Text(
              _granularity == 'daily'
                  ? 'Batas pengeluaran harian'
                  : (_granularity == 'weekly'
                      ? 'Batas pengeluaran mingguan'
                      : 'Batas pengeluaran bulanan'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppTheme.slateText,
              ),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap:
                  () => setState(
                    () => _showCustomKeyboard = !_showCustomKeyboard,
                  ),
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Rp ${_amountController.text.isEmpty ? '0' : _amountController.text}',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      color:
                          _amountController.text.isEmpty
                              ? AppTheme.mutedText
                              : AppTheme.deepInk,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
            ),
            if (previewText.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                previewText,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.electricCobalt,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ],
            const SizedBox(height: 14),
            AppGlassSheet.hairlineDivider(),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Peringatan saat terpakai',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.slateText,
                  ),
                ),
                Text(
                  '${_threshold.toInt()}%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepInk,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
              ),
              child: Slider(
                value: _threshold,
                min: 50,
                max: 100,
                divisions: 10,
                activeColor: AppTheme.electricCobalt,
                inactiveColor: AppTheme.deepInk.withValues(alpha: 0.1),
                onChanged: (val) => setState(() => _threshold = val),
              ),
            ),
            const Text(
              'Notifikasi dikirim sekali per periode jika melewati batas ini',
              style: TextStyle(fontSize: 11, color: AppTheme.slateText),
            ),
            if (_showCustomKeyboard) ...[
              const SizedBox(height: 10),
              AppGlassSheet.hairlineDivider(),
              SizedBox(
                height: 204,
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
            ],
            const SizedBox(height: 12),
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
                  _isSaving ? 'Menyimpan...' : 'Simpan Anggaran',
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
}
