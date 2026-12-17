import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/overspend_flow_coordinator.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/numeric_input_controller.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';
import '../widgets/numeric_keyboard.dart';
import '../widgets/modern_input_field.dart';
import '../widgets/amount_hero_input.dart';
import '../widgets/category_picker.dart';

class EditExpenseScreen extends StatefulWidget {
  final Expense expense;
  final Future<void> Function(
    Expense updatedExpense,
    Map<String, double> allocations,
    String? idempotencyKey,
  )
  onSave;

  const EditExpenseScreen({
    super.key,
    required this.expense,
    required this.onSave,
  });

  @override
  _EditExpenseScreenState createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late final NumericInputController _numericInput;

  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _amountFocusNode = FocusNode();

  late String _selectedCategory;
  late DateTime _selectedDate;
  late String _transactionType;

  bool _showCustomKeyboard = false;
  bool _isSaving = false;
  final String _submissionIdempotencyKey = const Uuid().v4();

  bool get _isSavingsTransaction =>
      widget.expense.planId != null ||
      widget.expense.category == Constants.savingsCategory;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.expense.title);
    final initialAmount = widget.expense.amount;
    _amountController = TextEditingController(
      text:
          initialAmount.isFinite && initialAmount > 0
              ? Formatters.formatNumberInput(initialAmount.round().toString())
              : '',
    );
    _numericInput = NumericInputController(controller: _amountController);
    _selectedCategory = widget.expense.category;
    _selectedDate = widget.expense.date;
    _transactionType = widget.expense.type;

    if (!_isSavingsTransaction) {
      final manual =
          _transactionType == 'expense'
              ? Constants.manualExpenseCategories
              : Constants.manualIncomeCategories;
      if (!manual.contains(_selectedCategory)) {
        _selectedCategory = manual.first;
      }
    }

    _titleFocusNode.addListener(() {
      if (_titleFocusNode.hasFocus) setState(() => _showCustomKeyboard = false);
    });

    _amountFocusNode.addListener(() {
      if (_amountFocusNode.hasFocus) {
        setState(() => _showCustomKeyboard = true);
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      }
    });

    _amountController.addListener(_numericInput.updateCursorPosition);
  }

  void _handleKeyPress(String key) {
    _numericInput.handleKeyPress(key);
  }

  void _handleBackspace() {
    _numericInput.handleBackspace();
  }

  /// Menambahkan nominal cepat ke nilai saat ini (pill +10rb dst).
  void _addQuickAmount(int value) {
    final current = Formatters.parseFormattedNumber(_amountController.text);
    _amountController.text = Formatters.formatNumberInput(
      (current + value).round().toString(),
    );
  }

  void _handleKeyboardSubmit() {
    final amount = Formatters.parseFormattedNumber(_amountController.text);
    if (amount > 0) {
      setState(() => _showCustomKeyboard = false);
      FocusScope.of(context).requestFocus(_titleFocusNode);
    }
  }

  void _onTitleSubmitted(String value) {
    _saveExpense();
  }

  /// Membalik mode transaksi antara Pengeluaran dan Pemasukan dengan 1 ketukan.
  void _toggleTransactionType() {
    setState(() {
      _transactionType = _transactionType == 'expense' ? 'income' : 'expense';
      if (_transactionType == 'income') {
        if (!Constants.manualIncomeCategories.contains(_selectedCategory)) {
          _selectedCategory = Constants.manualIncomeCategories.first;
        }
      } else {
        if (!Constants.manualExpenseCategories.contains(_selectedCategory)) {
          _selectedCategory = Constants.manualExpenseCategories.first;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      resizeToAvoidBottomInset: true,
      body: PastelMeshBackground(
        child: Column(
          children: [
            AppBar(
              toolbarHeight: 50,
              backgroundColor: Colors.transparent,
              elevation: 0,
              centerTitle: false,
              leading: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Center(
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.white),
                      ),
                      child: const Center(
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowLeft02,
                          color: AppTheme.deepInk,
                          size: 19,
                          strokeWidth: 1.9,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              title: const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Edit Transaksi',
                  style: TextStyle(
                    color: AppTheme.deepInk,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Center(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(18),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        borderRadius: 18,
                        child: Text(
                          DateFormat(
                            'd MMM yyyy',
                            'id_ID',
                          ).format(_selectedDate),
                          style: const TextStyle(
                            color: AppTheme.deepInk,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 6, bottom: 10),
                physics: const BouncingScrollPhysics(),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Kartu hero nominal + switch mode 1-tap + pill cepat
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: AmountHeroInput(
                          controller: _amountController,
                          transactionType: _transactionType,
                          onTapAmount: () {
                            setState(() => _showCustomKeyboard = true);
                            FocusScope.of(
                              context,
                            ).requestFocus(_amountFocusNode);
                          },
                          onClear: () => _amountController.clear(),
                          onQuickAdd: _addQuickAmount,
                          onToggleType:
                              _isSavingsTransaction
                                  ? null
                                  : _toggleTransactionType,
                        ),
                      ),

                      const SizedBox(height: 14),
                      if (_isSavingsTransaction)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildLockedSavingsCategory(context),
                        )
                      else
                        CategoryPicker(
                          selectedCategory: _selectedCategory,
                          transactionType: _transactionType,
                          horizontalPadding: 20,
                          onCategoryChanged:
                              (cat) => setState(() => _selectedCategory = cat),
                        ),

                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: ModernInputField(
                          controller: _titleController,
                          focusNode: _titleFocusNode,
                          hintText: 'Tambah catatan...',
                          hugeIcon: HugeIcons.strokeRoundedPencilEdit01,
                          compact: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: _onTitleSubmitted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Custom Keyboard (di atas CTA utama)
            AnimatedSize(
              duration: AppMotion.resolveDuration(context, AppMotion.fast),
              reverseDuration: AppMotion.resolveDuration(
                context,
                AppMotion.fast,
              ),
              curve: AppMotion.standard,
              alignment: Alignment.bottomCenter,
              child:
                  _showCustomKeyboard
                      ? SizedBox(
                        height: 224,
                        child: NumericKeyboard(
                          showToolbar: false,
                          transparentContainer: true,
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                          onKeyPressed: _handleKeyPress,
                          onBackspace: _handleBackspace,
                          onSubmit: _handleKeyboardSubmit,
                        ),
                      )
                      : const SizedBox.shrink(),
            ),

            // Action Button
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              color: Colors.transparent,
              child: SizedBox(
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.electricCobalt.withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveExpense,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.electricCobalt,
                      foregroundColor: AppTheme.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      elevation: 0,
                    ),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedTick02,
                      color: AppTheme.white,
                      size: 18,
                      strokeWidth: 2.2,
                    ),
                    label: Text(
                      _isSaving ? 'Menyimpan...' : 'Update Transaksi',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        final now = DateTime.now();
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          now.hour,
          now.minute,
          now.second,
        );
      });
    }
  }

  Future<void> _saveExpense() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    var completed = false;
    try {
      completed = await _performSave();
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

  Future<bool> _performSave() async {
    final amount = Formatters.parseFormattedNumber(_amountController.text);
    final amountError = MoneyAmountValidator.validatePositive(amount);
    if (amountError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(amountError)));
      return false;
    }

    try {
      final updatedExpense = widget.expense.copyWith(
        title: _titleController.text,
        amount: amount,
        date: _selectedDate,
        category: _selectedCategory,
        type: _transactionType,
      );

      if (_isSavingsTransaction) {
        await widget.onSave(
          updatedExpense,
          const {},
          _submissionIdempotencyKey,
        );
        return true;
      }

      final expenseProvider = Provider.of<ExpenseProvider>(
        context,
        listen: false,
      );
      final planProvider = Provider.of<PlanProvider>(context, listen: false);
      planProvider.reload();
      final evaluation = expenseProvider.evaluateEditExpenseShortfall(
        original: widget.expense,
        updated: updatedExpense,
        totalSavingsBalance: planProvider.totalSavingsBalance,
      );
      final allocations = await _resolveOverspend(
        evaluation,
        planProvider.plans,
      );
      if (allocations == null) return false;

      await widget.onSave(
        updatedExpense,
        allocations,
        _submissionIdempotencyKey,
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

  Future<Map<String, double>?> _resolveOverspend(
    ShortfallEvaluation evaluation,
    List<PlanItem> plans,
  ) async {
    if (evaluation.isSufficient) return const {};
    Map<String, double>? captured;
    final proceed = await handleOverspendFlow(
      context: context,
      evaluation: evaluation,
      plans: plans,
      executeAllocations: (allocations) async {
        captured = allocations;
      },
    );
    if (!proceed) return null;
    return captured ?? const {};
  }

  Widget _buildLockedSavingsCategory(BuildContext context) {
    final typeLabel = _transactionType == 'income' ? 'Penarikan' : 'Setoran';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppTheme.cobaltTint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.electricCobalt.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 18, color: AppTheme.deepInk),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mutasi tabungan · $typeLabel',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.deepInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tipe dan kategori dikunci agar saldo target tetap sinkron.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppTheme.slateText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _amountFocusNode.dispose();
    _titleFocusNode.dispose();
    _titleController.dispose();
    _amountController.dispose();
    _numericInput.dispose();
    super.dispose();
  }
}
