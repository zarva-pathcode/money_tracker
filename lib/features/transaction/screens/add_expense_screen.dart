import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/plan_item.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/glass_card.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/constants.dart';
import 'package:money_tracker/utils/formatters.dart';
import 'package:money_tracker/utils/numeric_input_controller.dart';
import 'package:money_tracker/services/subscription_service.dart';
import '../widgets/numeric_keyboard.dart';
import '../widgets/modern_input_field.dart';
import '../widgets/transaction_mode_segment.dart';
import '../widgets/amount_hero_input.dart';
import '../widgets/category_picker.dart';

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
      FocusScope.of(context).requestFocus(_amountFocusNode);
      final plans = Provider.of<PlanProvider>(context, listen: false).plans;
      _plans = plans.where((p) => p.currentAmount > 0).toList();
      // Cek subscription
      final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
      _isSubscription = SubscriptionService.isKnownSubscription(
        _titleController.text, expenseProvider.subscriptions,
      );
    });
  }

  void _onTitleChanged() {
    final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
    final isSub = SubscriptionService.isKnownSubscription(
      _titleController.text, expenseProvider.subscriptions,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      resizeToAvoidBottomInset: true,
      body: PastelMeshBackground(
        child: Column(
          children: [
            AppBar(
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
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.deepInk,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              title: const Text(
                'Catat Transaksi',
                style: TextStyle(
                  color: AppTheme.deepInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 6,
                ),
                physics: const BouncingScrollPhysics(),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TransactionModeSegment(
                        currentType: _transactionType,
                        onTypeChanged: (type) {
                          setState(() {
                            _transactionType = type;
                            _payFromSavings = false;
                            _selectedGoal = null;
                            if (type == 'income') {
                              if (!Constants.incomeCategories.contains(_selectedCategory)) {
                                _selectedCategory = Constants.incomeCategories.first;
                              }
                            } else {
                              if (!Constants.expenseCategories.contains(_selectedCategory)) {
                                _selectedCategory = Constants.expenseCategories.first;
                              }
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 14),

                      // Kartu hero nominal + pill cepat
                      AmountHeroInput(
                        controller: _amountController,
                        transactionType: _transactionType,
                        onTapAmount: () {
                          setState(() => _showCustomKeyboard = true);
                          FocusScope.of(context).requestFocus(_amountFocusNode);
                        },
                        onClear: () => _amountController.clear(),
                        onQuickAdd: _addQuickAmount,
                      ),

                      const SizedBox(height: 16),
                      CategoryPicker(
                        selectedCategory: _selectedCategory,
                        transactionType: _transactionType,
                        onCategoryChanged: (cat) => setState(() => _selectedCategory = cat),
                      ),

                      const SizedBox(height: 14),
                      // Note Input Modern
                      ModernInputField(
                        controller: _titleController,
                        focusNode: _titleFocusNode,
                        hintText: "Tambah catatan (mis. Belanja mingguan)...",
                        icon: Icons.edit_note_rounded,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _onTitleSubmitted,
                      ),
                      const SizedBox(height: 12),
                      if (_transactionType == 'expense' && _plans.isNotEmpty)
                        GlassCard(
                          padding: EdgeInsets.zero,
                          borderRadius: 20,
                          child: Column(
                            children: [
                              Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                clipBehavior: Clip.antiAlias,
                                child: SwitchListTile(
                                  title: const Text(
                                    'Bayar dari Tabungan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppTheme.deepInk,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Kurangi saldo ${_selectedGoal != null ? _selectedGoal!.title : 'goal'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.mutedText,
                                    ),
                                  ),
                                  value: _payFromSavings,
                                  onChanged: (val) => setState(() {
                                    _payFromSavings = val;
                                    if (val && _plans.isNotEmpty && _selectedGoal == null) {
                                      _selectedGoal = _plans.first;
                                    }
                                  }),
                                  activeThumbColor: AppTheme.white,
                                  activeTrackColor: AppTheme.electricCobalt,
                                  secondary: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.cobaltTint,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const FaIcon(
                                      FontAwesomeIcons.piggyBank,
                                      size: 16,
                                      color: AppTheme.electricCobalt,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                                  dense: true,
                                ),
                              ),
                              if (_payFromSavings) ...[
                                const Divider(height: 1, indent: 16, endIndent: 16),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                                  child: DropdownButtonFormField<PlanItem>(
                                    value: _selectedGoal,
                                    decoration: const InputDecoration(
                                      labelText: 'Pilih Tabungan',
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                    ),
                                    isExpanded: true,
                                    items: _plans.map((plan) {
                                      return DropdownMenuItem(
                                        value: plan,
                                        child: Text(
                                          '${plan.title} — ${NumberFormat.compactCurrency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0).format(plan.currentAmount)}',
                                          style: const TextStyle(fontSize: 13),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (plan) => setState(() {
                                      _selectedGoal = plan;
                                    }),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      if (_transactionType == 'expense') ...[
                        const SizedBox(height: 10),
                        _buildSubscriptionToggle(),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),

            // Custom Keyboard (di atas CTA utama)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: _showCustomKeyboard ? 236 : 0,
              child: _showCustomKeyboard
                  ? NumericKeyboard(
                      showToolbar: false,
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
                8,
                20,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              color: Colors.transparent,
              child: SizedBox(
                height: 52,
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
                  icon: const Icon(Icons.check_rounded, size: 20),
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

    final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
    final planProvider = Provider.of<PlanProvider>(context, listen: false);
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);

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
          final proceed = await expenseProvider.handleOverspendIfNeeded(
            amount: amount,
            payDay: settingsProvider.periodStartDay,
            context: context,
            planProvider: planProvider,
          );
          if (!proceed) return;
        }
        await expenseProvider.addExpense(
          newExpense,
          sttCategory: widget.preSelectedCategory,
        );
      }

      if (_isSubscription && _transactionType == 'expense') {
        expenseProvider.saveSubscriptionData(
          _titleController.text.toLowerCase().trim(),
          {
            'key': _titleController.text.toLowerCase().trim(),
            'title': _titleController.text,
            'category': _selectedCategory,
            'amount': amount,
            'dayOfMonth': _selectedDate.day,
            'isAutoDetected': false,
            'isActive': true,
          },
        );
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

  Widget _buildSubscriptionToggle() {
    return GlassCard(
      padding: EdgeInsets.zero,
      borderRadius: 20,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: SwitchListTile(
          title: const Text(
            'Langganan Rutin',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.deepInk,
            ),
          ),
          subtitle: const Text(
            'Transaksi berulang setiap bulan',
            style: TextStyle(fontSize: 11, color: AppTheme.mutedText),
          ),
          value: _isSubscription,
          onChanged: (v) => setState(() => _isSubscription = v),
          activeThumbColor: AppTheme.white,
          activeTrackColor: AppTheme.electricCobalt,
          secondary: FaIcon(
            FontAwesomeIcons.repeat,
            size: 16,
            color: _isSubscription
                ? AppTheme.electricCobalt
                : AppTheme.mutedText,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          dense: true,
        ),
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
