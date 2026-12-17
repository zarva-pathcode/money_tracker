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
import 'package:money_tracker/providers/subscription_provider.dart';
import 'package:money_tracker/services/cash_balance_service.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/overspend_flow_coordinator.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/money_amount_validator.dart';
import 'package:money_tracker/utils/numeric_input_controller.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';
import 'package:money_tracker/models/subscription.dart';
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
  final DateTime? preFilledDate; // Tanggal dari OCR struk
  final bool allowSubscriptionToggle;

  const AddExpenseScreen({
    super.key,
    this.preSelectedCategory,
    this.initialTransactionType,
    this.preFilledAmount,
    this.preFilledNote,
    this.preFilledDate,
    this.allowSubscriptionToggle = true,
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
  bool _isSaving = false;
  final String _submissionIdempotencyKey = const Uuid().v4();

  // Focus Nodes untuk mengatur perpindahan kursor
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _amountFocusNode = FocusNode();

  bool _showCustomKeyboard =
      true; // Default true agar langsung muncul saat dibuka

  /// Pencocokan aman case-insensitive; null berarti tidak ada kategori cocok.
  static String? _matchCategory(String raw, List<String> categories) {
    final needle = raw.trim().toLowerCase();
    for (final category in categories) {
      if (category.toLowerCase() == needle) return category;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _numericInput = NumericInputController(controller: _amountController);

    if (widget.initialTransactionType != null) {
      _transactionType = widget.initialTransactionType!;
      if (_transactionType == 'income') {
        _selectedCategory = Constants.manualIncomeCategories.first;
      }
    }

    final manualCategories =
        _transactionType == 'expense'
            ? Constants.manualExpenseCategories
            : Constants.manualIncomeCategories;

    if (widget.preSelectedCategory != null) {
      final matched = _matchCategory(
        widget.preSelectedCategory!,
        manualCategories,
      );
      if (matched != null) _selectedCategory = matched;
    }

    if (!manualCategories.contains(_selectedCategory)) {
      _selectedCategory = manualCategories.first;
    }

    if (widget.preFilledDate != null) {
      final date = widget.preFilledDate!;
      final now = DateTime.now();
      final safeDate = date.isAfter(now) ? now : date;
      _selectedDate = DateTime(safeDate.year, safeDate.month, safeDate.day);
    }

    final preFilledAmount = widget.preFilledAmount;
    if (preFilledAmount != null &&
        preFilledAmount.isFinite &&
        preFilledAmount > 0) {
      _amountController.text = Formatters.formatNumberInput(
        preFilledAmount.round().toString(),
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
      final subscriptionProvider = Provider.of<SubscriptionProvider>(
        context,
        listen: false,
      );
      setState(() {
        _plans = plans.where((p) => p.currentAmount > 0).toList();
        _isSubscription =
            widget.allowSubscriptionToggle &&
            SubscriptionService.isKnownSubscription(
              _titleController.text,
              subscriptionProvider.subscriptions,
            );
      });
    });
  }

  void _onTitleChanged() {
    if (!widget.allowSubscriptionToggle) return;
    final subscriptionProvider = Provider.of<SubscriptionProvider>(
      context,
      listen: false,
    );
    final isSub = SubscriptionService.isKnownSubscription(
      _titleController.text,
      subscriptionProvider.subscriptions,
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
      _payFromSavings = false;
      _selectedGoal = null;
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
                        color: AppTheme.white.withValues(alpha: 0.85),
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
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Catat Transaksi',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.deepInk,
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
                          style: Theme.of(
                            context,
                          ).textTheme.labelSmall?.copyWith(
                            color: AppTheme.deepInk,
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

                      AnimatedSize(
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.fast,
                        ),
                        reverseDuration: AppMotion.resolveDuration(
                          context,
                          AppMotion.fast,
                        ),
                        curve: AppMotion.standard,
                        alignment: Alignment.topCenter,
                        child:
                            _transactionType == 'expense'
                                ? Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    10,
                                    20,
                                    0,
                                  ),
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
                                    showSubscriptionOption:
                                        widget.allowSubscriptionToggle,
                                    onSubscriptionChanged:
                                        (v) =>
                                            setState(() => _isSubscription = v),
                                  ),
                                )
                                : const SizedBox.shrink(),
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
                      _isSaving
                          ? 'Menyimpan...'
                          : _transactionType == 'expense'
                          ? 'Simpan Pengeluaran'
                          : 'Simpan Pemasukan',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.white,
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
              onPrimary: AppTheme.white,
              onSurface: AppTheme.deepInk,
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
      if (completed && mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) _showMessage(mapTransactionError(error));
    } finally {
      if (!completed && mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _performSave() async {
    final amount = Formatters.parseFormattedNumber(_amountController.text);
    final amountError = MoneyAmountValidator.validatePositive(amount);
    if (amountError != null) {
      _showMessage(amountError);
      return false;
    }

    final expenseProvider = Provider.of<ExpenseProvider>(
      context,
      listen: false,
    );
    final planProvider = Provider.of<PlanProvider>(context, listen: false);
    final subscriptionProvider = Provider.of<SubscriptionProvider>(
      context,
      listen: false,
    );

    final newExpense = Expense(
      id: const Uuid().v4(),
      title: _titleController.text,
      amount: amount,
      date: _selectedDate,
      category: _selectedCategory,
      type: _transactionType,
    );

    try {
      planProvider.reload();
      final allocations = <String, double>{};

      if (_transactionType == 'expense') {
        if (_payFromSavings) {
          final selectedId = _selectedGoal?.id;
          if (selectedId == null) {
            _showMessage('Pilih target tabungan terlebih dahulu.');
            return false;
          }
          final freshGoal =
              planProvider.plans
                  .where((plan) => plan.id == selectedId)
                  .firstOrNull;
          if (freshGoal == null) {
            _showMessage(
              'Target tabungan sudah tidak tersedia. Muat ulang lalu coba lagi.',
            );
            return false;
          }
          if (freshGoal.currentAmount <= 0) {
            _showMessage(
              'Saldo tabungan "${freshGoal.title}" Rp 0. '
              'Bayar menggunakan kas dompet.',
            );
            return false;
          }

          if (amount <= freshGoal.currentAmount) {
            allocations[freshGoal.id] = amount;
          } else {
            final fromPlan = freshGoal.currentAmount;
            final fromWallet = amount - fromPlan;
            final confirmed = await _confirmSplit(
              freshGoal,
              fromPlan,
              fromWallet,
            );
            if (!confirmed) return false;
            allocations[freshGoal.id] = fromPlan;

            final otherPlans = planProvider.plans
                .where((plan) => plan.id != freshGoal.id)
                .toList(growable: false);
            final otherSavings = otherPlans
                .where((plan) => plan.currentAmount > 0)
                .fold<double>(0, (sum, plan) => sum + plan.currentAmount);
            final evaluation = expenseProvider.evaluateNewExpenseShortfall(
              amount: fromWallet,
              transactionDate: _selectedDate,
              totalSavingsBalance: otherSavings,
            );
            final extra = await _resolveOverspend(evaluation, otherPlans);
            if (extra == null) return false;
            allocations.addAll(extra);
          }
        } else {
          final evaluation = expenseProvider.evaluateNewExpenseShortfall(
            amount: amount,
            transactionDate: _selectedDate,
            totalSavingsBalance: planProvider.totalSavingsBalance,
          );
          final extra = await _resolveOverspend(evaluation, planProvider.plans);
          if (extra == null) return false;
          allocations.addAll(extra);
        }
      }

      final title = _titleController.text.trim();
      final subscriptionKey = SubscriptionService.normalizeKey(title);
      Subscription? existingSubscription;
      for (final item in subscriptionProvider.subscriptions) {
        if (item.key == subscriptionKey) {
          existingSubscription = item;
          break;
        }
      }
      final subscription =
          widget.allowSubscriptionToggle &&
                  _isSubscription &&
                  _transactionType == 'expense' &&
                  title.isNotEmpty
              ? Subscription(
                key: subscriptionKey,
                title: title,
                category: _selectedCategory,
                amount: amount,
                frequency:
                    existingSubscription?.frequency ??
                    SubscriptionFrequency.monthly,
                nextDueDate:
                    existingSubscription == null
                        ? SubscriptionService.addMonth(
                          _selectedDate,
                          anchorDay: _selectedDate.day,
                        )
                        : SubscriptionService.advanceAfterPayment(
                          existingSubscription,
                          now: _selectedDate,
                        ).nextDueDate,
                anchorDay: existingSubscription?.anchorDay ?? _selectedDate.day,
                anchorMonth:
                    existingSubscription?.anchorMonth ?? _selectedDate.month,
                reminderEnabled: existingSubscription?.reminderEnabled ?? true,
                isActive: existingSubscription?.isActive ?? true,
                isConfirmed: existingSubscription?.isConfirmed ?? true,
                isIgnored: existingSubscription?.isIgnored ?? false,
                source:
                    existingSubscription?.source ?? SubscriptionSource.manual,
                lastPaidAt: _selectedDate,
              )
              : null;

      await expenseProvider.saveExpensesWithAllocations(
        expenses: [newExpense],
        allocations: allocations,
        sttCategory: widget.preSelectedCategory,
        subscriptionKey: subscription?.key,
        subscriptionData: subscription?.toMap(),
        timestamp: _selectedDate,
        idempotencyKey: _submissionIdempotencyKey,
      );
      if (subscription != null) {
        await subscriptionProvider.load();
      }
      AppLogger.info(
        'TRANSACTION',
        'saved id=${newExpense.id} type=${newExpense.type} '
            'date=${newExpense.date.toIso8601String()} '
            'amount=${newExpense.amount} category=${newExpense.category}',
      );
      planProvider.reload();
      return true;
    } catch (error) {
      if (mounted) _showMessage(mapTransactionError(error));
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

  Future<bool> _confirmSplit(
    PlanItem plan,
    double fromPlan,
    double fromWallet,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder:
              (dialogContext) => AlertDialog(
                title: const Text('Bayar Split dari Tabungan?'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Saldo "${plan.title}" hanya '
                      '${Formatters.formatRupiah(fromPlan)}.',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sisa ${Formatters.formatRupiah(fromWallet)} akan memakai '
                      'kas dompet.',
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    key: const Key('split_confirm_button'),
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(
                      'Bayar Split (Rp ${Formatters.formatNumber(fromPlan.round())} '
                      'Tabungan + Rp ${Formatters.formatNumber(fromWallet.round())} Kas)',
                    ),
                  ),
                ],
              ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
