import 'package:flutter/material.dart';
import 'package:money_tracker/features/shell/screens/main_screen.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:money_tracker/utils/app_logger.dart';
import 'package:provider/provider.dart';

/// Kontrak keluar khusus alur planner first-launch.
///
/// Semua jalur wajib menandai flag selesai dan membangun ulang stack dengan
/// `MainScreen` sebagai root, sehingga tombol Back tidak pernah menutup ke
/// layar kosong.
class PlannerOnboardingNavigator {
  const PlannerOnboardingNavigator._();

  static Future<void> completeAndGoHome(
    BuildContext context, {
    WidgetBuilder? homeBuilder,
    String? message,
  }) async {
    await _markCompleted(context);
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (message != null && message.trim().isNotEmpty) {
      messenger
        ?..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppTheme.deepInk,
          ),
        );
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: homeBuilder ?? (_) => const MainScreen()),
      (_) => false,
    );
  }

  static Future<void> completeAndOpenAi(
    BuildContext context, {
    required WidgetBuilder aiBuilder,
    WidgetBuilder? homeBuilder,
  }) async {
    await _markCompleted(context);
    if (!context.mounted) return;

    final navigator = Navigator.of(context);
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: homeBuilder ?? (_) => const MainScreen()),
      (_) => false,
    );
    navigator.push(MaterialPageRoute(builder: aiBuilder));
  }

  static Future<void> _markCompleted(BuildContext context) async {
    try {
      await context.read<SettingsProvider>().markInitialPlannerFlowCompleted();
    } catch (error, stackTrace) {
      AppLogger.warn(
        'PLANNER',
        'Gagal menandai alur planner awal selesai',
        error,
      );
      AppLogger.debug('PLANNER', stackTrace.toString());
    }
  }
}
