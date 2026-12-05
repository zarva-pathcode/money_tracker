import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/services/overspend_service.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/overspend_flow_coordinator.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/numeric_input_controller.dart';
import 'package:money_tracker/services/subscription_service.dart';
import '../widgets/numeric_keyboard.dart';
import '../widgets/modern_input_field.dart';
import '../widgets/amount_hero_input.dart';
import '../widgets/category_picker.dart';
import '../widgets/transaction_options_card.dart';

class AddExpenseScreen extends StatefulWidget {
  final String? preSelectedCategory;
  final String? initialTransactionType; // 'expense' or 'income'
  final double? preFilledAmount;
  final String? preFilledNote; // Catatan dari OCR struk / voice

  const AddExpenseScreen({
    super.key,
    this.preSelectedCategory,
    this.initialTransactionType,
    this.preFilledAmount,
    this.preFilledNote,
  });

  @override
  _AddExpenseScreenState createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  late final NumericInputController _numericInput;

  String _selectedCategory = 'Makanan';
  DateTime _selectedDate = DateTime.now();
  String _transactionType = 'expense'; // 'expense' or 'income'

  bool _payFromSavings = false;
  PlanItem? _selectedGoal;
  List<PlanItem> _plans = [];
  bool _isSubscription = false;

  // Focus Nodes untuk mengatur perpindahan kursor
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _amountFocusNode = FocusNode();

  bool _showCustomKeyboard =
      true; // Default true agar langsung muncul saat dibuka

  @override
  void initState() {
    super.initState();
    _numericInput = NumericInputController(controller: _amountController);

    if (widget.initialTransactionType != null) {
      _transactionType = widget.initialTransactionType!;
      if (_transactionType == 'income') {
        _selectedCategory = Constants.incomeCategories.first;
      }
    }

    if (widget.preSelectedCategory != null) {
      _selectedCategory = widget.preSelectedCategory!;
    }

    if (widget.preFilledAmount != null && widget.preFilledAmount! > 0) {
      _amountController.text = Formatters.formatNumberInput(
        widget.preFilledAmount!.toInt().toString(),
      );
    }

    if (widget.preFilledNote != null && widget.preFilledNote!.isNotEmpty) {
      _titleController.text = widget.preFilledNote!;
    }

    _titleFocusNode.addListener(() {
      if (_titleFocusNode.hasFocus) {
        setState(() => _showCustomKeyboard = false);
      }
    });

    _amountFocusNode.addListener(() {
      if (_amountFocusNode.hasFocus) {
        setState(() => _showCustomKeyboard = true);
        SystemChannels.textInput.invokeMethod('TextInput.hide');
      }
    });

    _amountController.addListener(_numericInput.updateCursorPosition);
    _titleController.addListener(_onTitleChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusScope.of(context).requestFocus(_amountFocusNode);
      final plans = Provider.of<PlanProvider>(context, listen: false).plans;
      final expenseProvider = Provider.of<ExpenseProvider>(
        context,
        listen: false,
      );
      setState(() {
        _plans = plans.where((p) => p.currentAmount > 0).toList();
        _isSubscription = SubscriptionService.isKnownSubscription(
          _titleController.text,
          expenseProvider.subscriptions,
        );
      });
    });
  }

  void _onTitleChanged() {
    final expenseProvider = Provider.of<ExpenseProvider>(
      context,
      listen: false,
    );
    final isSub = SubscriptionService.isKnownSubscription(
      _titleController.text,
      expenseProvider.subscriptions,
    );
    if (isSub != _isSubscription) {
      setState(() => _isSubscription = isSub);
    }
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
      (current + value).toInt().toString(),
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
      _payFromSavings = false;
      _selectedGoal = null;
      if (_transactionType == 'income') {
        if (!Constants.incomeCategories.contains(_selectedCategory)) {
          _selectedCategory = Constants.incomeCategories.first;
        }
      } else {
        if (!Constants.expenseCategories.contains(_selectedCategory)) {
          _selectedCategory = Constants.expenseCategories.first;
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
                  'Catat Transaksi',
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
                          onToggleType: _toggleTransactionType,
                        ),
                      ),

                      const SizedBox(height: 14),
                      CategoryPicker(
                        selectedCategory: _selectedCategory,
                        transactionType: _transactionType,
                        horizontalPadding: 20,
                        onCategoryChanged:
                            (cat) => setState(() => _selectedCategory = cat),
                      ),

                      const SizedBox(height: 14),
                      // Input catatan ringkas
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

                      if (_transactionType == 'expense') ...[
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: TransactionOptionsCard(
                            plans: _plans,
                            payFromSavings: _payFromSavings,
                            selectedGoal: _selectedGoal,
                            onPayFromSavingsChanged:
                                (val) => setState(() {
                                  _payFromSavings = val;
                                  if (val &&
                                      _plans.isNotEmpty &&
                                      _selectedGoal == null) {
                                    _selectedGoal = _plans.first;
                                  }
                                }),
                            onGoalChanged:
                                (plan) => setState(() {
                                  _selectedGoal = plan;
                                }),
                            isSubscription: _isSubscription,
                            onSubscriptionChanged:
                                (v) => setState(() => _isSubscription = v),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Custom Keyboard (di atas CTA utama)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: _showCustomKeyboard ? 224 : 0,
              child:
                  _showCustomKeyboard
                      ? NumericKeyboard(
                        showToolbar: false,
                        transparentContainer: true,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                        onKeyPressed: _handleKeyPress,
                        onBackspace: _handleBackspace,
                        onSubmit: _handleKeyboardSubmit,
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
                    onPressed: () => _saveExpense(),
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
                      _transactionType == 'expense'
                          ? 'Simpan Pengeluaran'
                          : 'Simpan Pemasukan',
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
    final amount = Formatters.parseFormattedNumber(_amountController.text);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Jumlah harus lebih dari 0")),
      );
      return;
    }

    final expenseProvider = Provider.of<ExpenseProvider>(
      context,
      listen: false,
    );
    final planProvider = Provider.of<PlanProvider>(context, listen: false);

    final newExpense = Expense(
      id: const Uuid().v4(),
      title: _titleController.text,
      amount: amount,
      date: _selectedDate,
      category: _selectedCategory,
      type: _transactionType,
    );

    try {
      // Mode: Bayar dari Tabungan — validasi saldo & eksekusi atomik via SavingsService
      if (_payFromSavings &&
          _transactionType == 'expense' &&
          _selectedGoal != null) {
        if (amount > _selectedGoal!.currentAmount) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Saldo tabungan "${_selectedGoal!.title}" tidak mencukupi (tersedia ${Formatters.formatRupiah(_selectedGoal!.currentAmount)})',
              ),
            ),
          );
          return;
        }
        await planProvider.payExpenseFromPlan(
          planId: _selectedGoal!.id,
          expense: newExpense,
          expenseProvider: expenseProvider,
        );
      } else {
        if (_transactionType == 'expense') {
          final evaluation = expenseProvider.evaluateNewExpenseShortfall(
            amount: amount,
            transactionDate: _selectedDate,
            totalSavingsBalance: planProvider.totalSavingsBalance,
          );
          final proceed = await handleOverspendFlow(
            context: context,
            evaluation: evaluation,
            plans: planProvider.plans,
            executeAllocations:
                (allocations) => OverspendService.executeAllocations(
                  allocations: allocations,
                  plans: planProvider.plans,
                  expenseProvider: expenseProvider,
                  planProvider: planProvider,
                ),
          );
          if (!proceed) return;
        }
        await expenseProvider.addExpense(
          newExpense,
          sttCategory: widget.preSelectedCategory,
        );
      }

      if (_isSubscription && _transactionType == 'expense') {
        expenseProvider
            .saveSubscriptionData(_titleController.text.toLowerCase().trim(), {
              'key': _titleController.text.toLowerCase().trim(),
              'title': _titleController.text,
              'category': _selectedCategory,
              'amount': amount,
              'dayOfMonth': _selectedDate.day,
              'isAutoDetected': false,
              'isActive': true,
            });
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menyimpan transaksi. Silakan coba lagi.'),
          ),
        );
      }
    }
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
