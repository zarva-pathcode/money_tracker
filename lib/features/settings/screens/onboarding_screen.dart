import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:money_tracker/features/planner/screens/financial_planner_wizard_screen.dart';
import 'package:money_tracker/features/planner/screens/planner_onboarding_navigator.dart';
import 'package:money_tracker/features/shell/screens/main_screen.dart';
import 'package:money_tracker/features/transaction/screens/add_expense_screen.dart';
import 'package:money_tracker/main.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/shared/widgets/pastel_mesh_background.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:provider/provider.dart';

import '../widgets/onboarding_privacy_sheet.dart';
import '../widgets/onboarding_visual_stages.dart';

/// Layar Onboarding (First-Launch) 3 slide bergaya Soft Glassmorphism &
/// Pastel Mesh yang menyambung langsung ke Smart Financial Planner.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    this.showPlannerAfterOnboarding = false,
    this.homeBuilder,
  });

  final bool showPlannerAfterOnboarding;

  /// Override opsional untuk layar Beranda saat pengujian widget.
  final WidgetBuilder? homeBuilder;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.title,
    required this.subtitle,
    required this.stage,
  });

  final String title;
  final String subtitle;
  final Widget stage;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _isSubmitting = false;

  static const List<_OnboardingSlideData> _slides = <_OnboardingSlideData>[
    _OnboardingSlideData(
      title: 'Catat pengeluaran dalam hitungan detik',
      subtitle:
          'Pindai struk otomatis atau catat manual secara offline, semua tersimpan aman di perangkatmu.',
      stage: OnboardingOpticalStage(),
    ),
    _OnboardingSlideData(
      title: 'Tanya kondisi keuanganmu kapan saja',
      subtitle:
          'Dapatkan analisis pengeluaran personal dari Asisten AI, lengkap dengan dukungan API Key pribadi.',
      stage: OnboardingAiInsightStage(),
    ),
    _OnboardingSlideData(
      title: 'Susun rencana finansial yang pas untukmu',
      subtitle:
          'Jawab beberapa pertanyaan singkat agar aplikasi menghitung batas anggaran dan target tabungan idealmu.',
      stage: OnboardingPlannerTiersStage(),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToLastSlide() {
    if (_isSubmitting) return;
    final duration = AppMotion.resolveDuration(context, AppMotion.normal);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(_slides.length - 1);
      return;
    }
    _pageController.animateToPage(
      _slides.length - 1,
      duration: duration,
      curve: AppMotion.smoothOut,
    );
  }

  void _goToNextSlide() {
    if (_isSubmitting) return;
    final duration = AppMotion.resolveDuration(context, AppMotion.normal);
    if (duration == Duration.zero) {
      final next = (_currentIndex + 1).clamp(0, _slides.length - 1);
      _pageController.jumpToPage(next);
      return;
    }
    _pageController.nextPage(duration: duration, curve: AppMotion.smoothOut);
  }

  Future<void> _markOnboardingSeenSafely(SettingsProvider settings) async {
    try {
      await settings.setOnboardingSeen();
    } catch (error, stackTrace) {
      AppLogger.warn(
        'ONBOARDING',
        'Gagal menyimpan status onboarding, lanjut navigasi',
        error,
      );
      AppLogger.debug('ONBOARDING', stackTrace.toString());
    }
  }

  Future<void> _startPlannerOrHome() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final settings = context.read<SettingsProvider>();
    await _markOnboardingSeenSafely(settings);
    if (!mounted) return;

    if (widget.showPlannerAfterOnboarding &&
        !settings.hasCompletedInitialPlannerFlow) {
      await Navigator.of(context).pushReplacement(
        SharedAxisPageRoute<void>(
          axis: Axis.horizontal,
          builder:
              (_) => FinancialPlannerWizardScreen(
                isOnboardingFlow: true,
                onboardingHomeBuilder: widget.homeBuilder,
              ),
        ),
      );
      return;
    }

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: widget.homeBuilder ?? (_) => const MainScreen(),
      ),
    );
    _handlePendingWidgetAfterOnboarding();
  }

  Future<void> _skipDirectlyToHome() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final settings = context.read<SettingsProvider>();
    await _markOnboardingSeenSafely(settings);
    if (!mounted) return;

    await PlannerOnboardingNavigator.completeAndGoHome(
      context,
      homeBuilder: widget.homeBuilder,
    );
    _handlePendingWidgetAfterOnboarding();
  }

  void _handlePendingWidgetAfterOnboarding() {
    if (pendingWidgetUri == null) return;
    final uri = pendingWidgetUri!;
    pendingWidgetUri = null;
    final category = uri.queryParameters['category'];

    // Beri jeda agar MainScreen selesai terpasang sebelum push layar transaksi.
    Future.delayed(const Duration(milliseconds: 100), () {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder:
              (_) => AddExpenseScreen(
                preSelectedCategory: category == 'empty' ? null : category,
              ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PastelMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              _OnboardingTopBar(
                isLastPage: isLastPage,
                onSkipToLast: _jumpToLastSlide,
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemCount: _slides.length,
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight - 22).clamp(
                                0,
                                double.infinity,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: KeyedSubtree(
                                    key: ValueKey<String>(
                                      'onboarding_stage_${index}_${index == _currentIndex}',
                                    ),
                                    child: slide.stage,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        slide.title,
                                        style: const TextStyle(
                                          color: AppTheme.deepInk,
                                          fontSize: 23,
                                          fontWeight: FontWeight.w700,
                                          height: 1.28,
                                          letterSpacing: -0.45,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        slide.subtitle,
                                        style: const TextStyle(
                                          color: AppTheme.slateText,
                                          fontSize: 13.5,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              _OnboardingBottomDock(
                currentIndex: _currentIndex,
                totalSlides: _slides.length,
                isLastPage: isLastPage,
                isSubmitting: _isSubmitting,
                onNext: _goToNextSlide,
                onStartPlanner: _startPlannerOrHome,
                onSkipToHome: _skipDirectlyToHome,
                onOpenPrivacy: () => OnboardingPrivacySheet.show(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingTopBar extends StatelessWidget {
  const _OnboardingTopBar({
    required this.isLastPage,
    required this.onSkipToLast,
  });

  final bool isLastPage;
  final VoidCallback onSkipToLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
            ),
            child: const Center(
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedWallet01,
                color: AppTheme.deepInk,
                size: 14,
                strokeWidth: 1.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Money Tracker',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppTheme.deepInk,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.15,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (!isLastPage)
            TextButton(
              key: const Key('onboarding_skip_top_button'),
              onPressed: onSkipToLast,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.slateText,
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Lewati',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            )
          else
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                child: const Text(
                  'Langkah akhir',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.slateText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OnboardingBottomDock extends StatelessWidget {
  const _OnboardingBottomDock({
    required this.currentIndex,
    required this.totalSlides,
    required this.isLastPage,
    required this.isSubmitting,
    required this.onNext,
    required this.onStartPlanner,
    required this.onSkipToHome,
    required this.onOpenPrivacy,
  });

  final int currentIndex;
  final int totalSlides;
  final bool isLastPage;
  final bool isSubmitting;
  final VoidCallback onNext;
  final VoidCallback onStartPlanner;
  final VoidCallback onSkipToHome;
  final VoidCallback onOpenPrivacy;

  @override
  Widget build(BuildContext context) {
    final maxDockHeight = MediaQuery.sizeOf(context).height * 0.52;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxDockHeight),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(totalSlides, (index) {
                    final active = index == currentIndex;
                    return AnimatedContainer(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.smoothOut,
                      margin: const EdgeInsets.only(right: 6),
                      height: 6,
                      width: active ? 28 : 8,
                      decoration: BoxDecoration(
                        color:
                            active
                                ? AppTheme.deepInk
                                : AppTheme.deepInk.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    );
                  }),
                ),
                Text(
                  '${currentIndex + 1} / $totalSlides',
                  style: const TextStyle(
                    color: AppTheme.mutedText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            key:
                isLastPage
                    ? const Key('onboarding_start_planner_button')
                    : const Key('onboarding_next_button'),
            onPressed:
                isSubmitting ? null : (isLastPage ? onStartPlanner : onNext),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.deepInk,
              foregroundColor: AppTheme.white,
              disabledBackgroundColor: AppTheme.deepInk.withValues(alpha: 0.5),
              minimumSize: const Size.fromHeight(54),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    isLastPage ? 'Mulai Susun Rencana' : 'Lanjut',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowRight02,
                  color: AppTheme.white,
                  size: 17,
                  strokeWidth: 1.9,
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            reverseDuration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.standard,
            alignment: Alignment.topCenter,
            child: FadeThroughSwitcher(
              duration: AppMotion.fast,
              alignment: Alignment.topCenter,
              child:
                  isLastPage
                      ? Column(
                        key: const ValueKey<String>('onboarding_last_actions'),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 6),
                          TextButton(
                            key: const Key('onboarding_skip_to_home_button'),
                            onPressed: isSubmitting ? null : onSkipToHome,
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.slateText,
                              minimumSize: const Size.fromHeight(42),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Lewati dulu, langsung ke Beranda',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Bisa diubah atau disusun ulang kapan saja di Statistik & Pengaturan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                          Center(
                            child: TextButton(
                              key: const Key('onboarding_privacy_link'),
                              onPressed: onOpenPrivacy,
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.slateText,
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Kebijakan Privasi',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                      : const SizedBox.shrink(
                        key: ValueKey<String>('onboarding_empty_actions'),
                      ),
            ),
          ),
          ],
        ),
      ),
    );
  }
}
