import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/shared/widgets/overspend_flow_coordinator.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';
import 'package:money_tracker/utils/deep_link_router.dart';
import 'package:money_tracker/utils/single_flight_guard.dart';
import 'package:money_tracker/features/home/screens/home_screen.dart';
import 'package:money_tracker/features/ai/screens/ai_assistant_screen.dart';
import 'package:money_tracker/features/report/screens/monthly_report_screen.dart';
import 'package:money_tracker/features/plan/screens/plan_screen.dart';
import 'package:money_tracker/features/settings/screens/settings_screen.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/features/scan/screens/scan_receipt_screen.dart';
import 'package:money_tracker/features/settings/screens/subscription_screen.dart';
import 'package:money_tracker/services/speech_service.dart';
import 'package:money_tracker/services/ocr_service.dart';
import 'package:money_tracker/services/transaction_parser_service.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/main.dart';
import 'package:money_tracker/services/voice_transaction_service.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/fade_indexed_stack.dart';
import '../widgets/main_bottom_nav.dart';
import '../widgets/voice_fab.dart';
import '../widgets/voice_recording_overlay.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  final GlobalKey<PlanScreenState> _planKey = GlobalKey<PlanScreenState>();

  final SpeechService _speechService = SpeechService();
  final SingleFlightExecutor _voiceExecution = SingleFlightExecutor();
  bool _isRecording = false;
  bool _isProcessing = false;
  String _liveText = '';
  late AnimationController _pulseController;
  double _cancelProgress = 0;
  bool _isCancelling = false;

  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _screens = [
      HomeScreen(
        onAddExpenseTap:
            () => _push(
              const AddExpenseScreen(initialTransactionType: 'expense'),
            ),
        onScanTap: _startScanFromHome,
        onSavingsTap: () => _onNavItemSelected(2, goToGoals: true),
        onRecurringTap: () => _push(const SubscriptionScreen()),
        onManageBudgetTap: () => _onNavItemSelected(2),
      ),
      const MonthlyReportScreen(),
      PlanScreen(key: _planKey),
      SettingsScreen(onOpenAiAssistant: _openAiAssistant),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (pendingWidgetUri != null) {
        final uri = pendingWidgetUri!;
        pendingWidgetUri = null;
        final action = DeepLinkRouter.parse(uri);

        switch (action.type) {
          case DeepLinkActionType.home:
            return;
          case DeepLinkActionType.startVoice:
            _startRecording();
            return;
          case DeepLinkActionType.addTransaction:
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) =>
                        AddExpenseScreen(preSelectedCategory: action.category),
              ),
            );
            return;
        }
      }
    });

    onWidgetVoiceTrigger = _startRecording;
  }

  @override
  void dispose() {
    onWidgetVoiceTrigger = null;
    _pulseController.dispose();
    _speechService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: PastelMeshBackground(
        child: Stack(
          children: [
            FadeIndexedStack(index: _currentIndex, children: _screens),
            if (_isRecording)
              VoiceRecordingOverlay(
                liveText: _liveText,
                cancelProgress: _cancelProgress,
                isCancelling: _isCancelling,
                pulseController: _pulseController,
                onDone: _stopAndSave,
              ),
            if (!keyboardVisible)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      MainBottomNav(
                        currentIndex: _currentIndex,
                        onItemSelected: _onNavItemSelected,
                      ),
                      Positioned(
                        bottom: 24,
                        child: VoiceFab(
                          isRecording: _isRecording,
                          onTap: () => _showAddTransactionBottomSheet(context),
                          onRecordStart: _startRecording,
                          onRecordEnd:
                              (cancelled) =>
                                  cancelled
                                      ? _cancelRecording()
                                      : _stopAndSave(),
                          onCancelStateChanged:
                              (progress, cancelling) => setState(() {
                                _cancelProgress = progress;
                                _isCancelling = cancelling;
                              }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_isProcessing) const VoiceProcessingOverlay(),
          ],
        ),
      ),
    );
  }

  void _onNavItemSelected(int index, {bool goToGoals = false}) {
    if (index == 2) {
      if (goToGoals) {
        _planKey.currentState?.switchToGoalsTab();
      } else {
        _planKey.currentState?.resetToBudgetTab();
      }
    }
    setState(() => _currentIndex = index);
  }

  Future<void> _startRecording() async {
    if (_voiceExecution.isInFlight('voice-stop-save') || _isProcessing) return;
    final init = await _speechService.initializeWithStatus();
    if (!init.isReady) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                init.message,
                style: const TextStyle(color: AppTheme.white),
              ),
              backgroundColor: AppTheme.deepInk,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      return;
    }

    setState(() {
      _isRecording = true;
      _liveText = '';
    });
    _pulseController.repeat(reverse: true);

    _speechService.startListening(
      onResult: (text) {
        if (mounted) {
          setState(() => _liveText = text);
        }
      },
      onError: (error) {
        if (mounted) _cancelRecording();
      },
    );
  }

  Future<void> _stopAndSave() {
    return _voiceExecution.run(
      operationKey: 'voice-stop-save',
      action: _performStopAndSave,
    );
  }

  Future<void> _performStopAndSave() async {
    if (!_isRecording) return;

    final idempotencyKey = const Uuid().v4();
    try {
      await _speechService.stopListening();
      _pulseController.stop();
      _pulseController.reset();

      final text = _liveText.trim();
      if (mounted) {
        setState(() {
          _isRecording = false;
          _liveText = '';
          _isProcessing = true;
        });
      }

      if (text.length < 5) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Teks terlalu pendek, tidak ada transaksi disimpan',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final results = await Future(() => TransactionParserService.parse(text));
      if (results.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tidak dapat mengenali transaksi dari suara'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      final expenseProvider = Provider.of<ExpenseProvider>(
        context,
        listen: false,
      );

      final netAdditionalExpense = VoiceTransactionService.calculateNetExpense(
        results,
      );
      final allocations =
          netAdditionalExpense > 0
              ? await _handleOverspend(netAdditionalExpense)
              : const <String, double>{};
      if (allocations == null) return;
      if (!mounted) return;

      final expenses = VoiceTransactionService.buildExpenses(results);
      final planProvider = Provider.of<PlanProvider>(context, listen: false);
      await expenseProvider.saveExpensesWithAllocations(
        expenses: expenses,
        allocations: allocations,
        timestamp: DateTime.now(),
        idempotencyKey: idempotencyKey,
      );
      planProvider.reload();

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✓ ${expenses.length} transaksi berhasil ditambahkan',
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mapTransactionError(error)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isRecording = false;
        });
      }
    }
  }

  Future<Map<String, double>?> _handleOverspend(
    double netAdditionalExpense,
  ) async {
    final expenseProvider = Provider.of<ExpenseProvider>(
      context,
      listen: false,
    );
    final planProvider = Provider.of<PlanProvider>(context, listen: false);

    if (mounted) setState(() => _isProcessing = false);
    planProvider.reload();

    final evaluation = expenseProvider.evaluateNewExpenseShortfall(
      amount: netAdditionalExpense,
      transactionDate: DateTime.now(),
      totalSavingsBalance: planProvider.totalSavingsBalance,
    );
    Map<String, double>? captured;
    final proceed = await handleOverspendFlow(
      context: context,
      evaluation: evaluation,
      plans: planProvider.plans,
      executeAllocations: (allocations) async {
        captured = allocations;
      },
    );

    if (mounted) setState(() => _isProcessing = true);
    if (!proceed) return null;
    return captured ?? const {};
  }

  void _cancelRecording() {
    if (_voiceExecution.isInFlight('voice-stop-save')) return;
    if (!_isRecording) return;
    _speechService.stopListening();
    _pulseController.stop();
    _pulseController.reset();
    setState(() {
      _isRecording = false;
      _liveText = '';
    });
  }

  Future<void> _startScanFlow() async {
    Navigator.pop(context);
    await _startScanFromHome();
  }

  Future<void> _startScanFromHome() async {
    final result = await OcrService.scanDocument();
    if (!mounted) return;

    if (result.status == ScanReceiptStatus.success &&
        result.imagePath != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ScanReceiptScreen(initialImagePath: result.imagePath),
        ),
      );
      return;
    }
    if (result.status == ScanReceiptStatus.cancelled) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.message ??
                'Gagal memindai struk. Coba lagi dengan pencahayaan yang cukup.',
            style: const TextStyle(color: AppTheme.white),
          ),
          backgroundColor: AppTheme.deepInk,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showAddTransactionBottomSheet(BuildContext context) {
    showAddTransactionSheet(
      context: context,
      onSelectExpense:
          () =>
              _push(const AddExpenseScreen(initialTransactionType: 'expense')),
      onSelectIncome:
          () => _push(const AddExpenseScreen(initialTransactionType: 'income')),
      onScanReceipt: _startScanFlow,
      onManageSubscription: () => _push(const SubscriptionScreen()),
    );
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _openAiAssistant() {
    _push(AiAssistantScreen(onOpenStatistics: () => _onNavItemSelected(1)));
  }
}
