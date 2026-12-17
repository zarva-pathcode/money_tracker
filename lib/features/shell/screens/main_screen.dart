import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/shared/widgets/overspend_flow_coordinator.dart';
import 'package:money_tracker/utils/transaction_error_mapper.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:money_tracker/utils/deep_link_router.dart';
import 'package:money_tracker/utils/single_flight_guard.dart';
import 'package:money_tracker/features/home/screens/home_screen.dart';
import 'package:money_tracker/features/ai/screens/ai_assistant_screen.dart';
import 'package:money_tracker/features/report/screens/monthly_report_screen.dart';
import 'package:money_tracker/features/plan/screens/plan_screen.dart';
import 'package:money_tracker/features/settings/screens/settings_screen.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/features/scan/screens/custom_camera_screen.dart';
import 'package:money_tracker/features/settings/screens/subscription_screen.dart';
import 'package:money_tracker/services/speech_service.dart';
import 'package:money_tracker/services/transaction_parser_service.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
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
  final SpeechService? speechService;

  const MainScreen({super.key, this.speechService});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  final GlobalKey<PlanScreenState> _planKey = GlobalKey<PlanScreenState>();

  late final SpeechService _speechService;
  final SingleFlightExecutor _voiceExecution = SingleFlightExecutor();
  bool _isRecording = false;
  bool _isStarting = false;
  bool _isProcessing = false;
  int _startToken = 0;
  String _liveText = '';
  double _soundLevel = 0;
  late AnimationController _pulseController;
  double _cancelProgress = 0;
  bool _isCancelling = false;

  List<Widget> _buildScreens() {
    return [
      HomeScreen(
        isActive: _currentIndex == 0,
        onAddExpenseTap:
            () => _push(
              const AddExpenseScreen(initialTransactionType: 'expense'),
            ),
        onScanTap: _startScanFromHome,
        onSavingsTap: () => _onNavItemSelected(2, goToGoals: true),
        onAiTap: _openAiAssistant,
        onManageBudgetTap: () => _onNavItemSelected(2),
      ),
      MonthlyReportScreen(
        isActive: _currentIndex == 1,
        onAiTap: _openAiAssistant,
      ),
      PlanScreen(key: _planKey, isActive: _currentIndex == 2),
      const SettingsScreen(),
    ];
  }

  @override
  void initState() {
    super.initState();
    _speechService = widget.speechService ?? SpeechService();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_speechService.prewarmIfPermitted());
      }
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

    onWidgetVoiceTrigger = () {
      unawaited(_startRecording());
    };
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
            FadeIndexedStack(index: _currentIndex, children: _buildScreens()),
            if (_isRecording)
              VoiceRecordingOverlay(
                liveText: _liveText,
                soundLevel: _soundLevel,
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
                          onTap: () {
                            if (_isRecording || _isStarting || _isProcessing) {
                              return;
                            }
                            _showAddTransactionBottomSheet(context);
                          },
                          onRecordStart: () {
                            unawaited(_startRecording(holdToTalk: true));
                          },
                          onRecordEnd: _handleRecordEnd,
                          onCancelStateChanged: (progress, cancelling) {
                            if (!mounted) return;
                            setState(() {
                              _cancelProgress = progress;
                              _isCancelling = cancelling;
                            });
                          },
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

  Future<void> _startRecording({bool holdToTalk = false}) async {
    if (_voiceExecution.isInFlight('voice-stop-save') ||
        _isProcessing ||
        _isRecording ||
        _isStarting) {
      return;
    }

    final token = ++_startToken;
    _isStarting = true;

    SpeechInitResult init;
    try {
      init = await _speechService.initializeWithStatus();
    } catch (error, stackTrace) {
      AppLogger.warn('SPEECH', 'Gagal menyiapkan mikrofon', error);
      AppLogger.debug('SPEECH', stackTrace.toString());
      init = SpeechInitResult.error;
    }

    if (!mounted || token != _startToken) return;
    if (!init.isReady) {
      _isStarting = false;
      _showSpeechMessage(init.message);
      return;
    }

    setState(() {
      _isStarting = false;
      _isRecording = true;
      _liveText = '';
      _soundLevel = 0;
      _cancelProgress = 0;
      _isCancelling = false;
    });
    if (!AppMotion.shouldReduceMotion(context)) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.value = 0.5;
    }

    unawaited(
      _speechService.startListening(
        onResult: (text) {
          if (mounted && _isRecording) {
            setState(() => _liveText = text);
          }
        },
        onError: _handleSpeechError,
        holdToTalk: holdToTalk,
        onSoundLevel: (level) {
          if (!mounted || !_isRecording) return;
          if ((level - _soundLevel).abs() < 0.02) return;
          setState(() => _soundLevel = level);
        },
      ),
    );
  }

  void _handleRecordEnd(bool cancelled) {
    if (cancelled) {
      _cancelRecording();
      return;
    }
    if (_isStarting) {
      _cancelRecording();
      return;
    }
    if (_isRecording) {
      _stopAndSave();
    }
  }

  void _handleSpeechError(String? error) {
    if (!mounted) return;
    final message = SpeechService.friendlyErrorMessage(error);
    _cancelRecording();
    _showSpeechMessage(message);
  }

  void _showSpeechMessage(String message) {
    if (!mounted || message.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: AppTheme.white)),
          backgroundColor: AppTheme.deepInk,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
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
      final text = (await _speechService.stopListening()).trim();
      _pulseController.stop();
      _pulseController.reset();

      if (mounted) {
        setState(() {
          _isRecording = false;
          _liveText = '';
          _soundLevel = 0;
          _isProcessing = true;
          _cancelProgress = 0;
          _isCancelling = false;
        });
      }

      if (text.length < 5) {
        _showSpeechMessage(TransactionParserService.notTransactionGuidance);
        return;
      }

      final results = await Future(() => TransactionParserService.parse(text));
      if (results.isEmpty) {
        _showSpeechMessage(TransactionParserService.notTransactionGuidance);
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
      _showSpeechMessage(mapTransactionError(error));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isRecording = false;
          _isStarting = false;
          _liveText = '';
          _soundLevel = 0;
          _cancelProgress = 0;
          _isCancelling = false;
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
    if (!_isRecording && !_isStarting) return;
    _startToken++;
    _isStarting = false;
    unawaited(_speechService.cancelListening());
    _pulseController.stop();
    _pulseController.reset();
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _liveText = '';
      _soundLevel = 0;
      _cancelProgress = 0;
      _isCancelling = false;
    });
  }

  Future<void> _startScanFromHome() async {
    AppLogger.debug('OCR', 'Alur scan dari Beranda dimulai');
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CustomCameraScreen()),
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
      onScanReceipt: _startScanFromHome,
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
