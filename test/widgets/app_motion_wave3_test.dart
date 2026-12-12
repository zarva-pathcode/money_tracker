import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:money_tracker/features/ai/widgets/ai_loading_view.dart';
import 'package:money_tracker/features/ai/widgets/ai_result_view.dart';
import 'package:money_tracker/features/report/screens/monthly_report_detail_screen.dart';
import 'package:money_tracker/features/report/screens/monthly_report_screen.dart';
import 'package:money_tracker/features/report/widgets/expense_chart.dart';
import 'package:money_tracker/features/report/widgets/yearly_charts.dart';
import 'package:money_tracker/features/scan/screens/custom_camera_screen.dart';
import 'package:money_tracker/features/scan/screens/receipt_preview_crop_screen.dart';
import 'package:money_tracker/features/scan/screens/scan_receipt_screen.dart';
import 'package:money_tracker/features/scan/widgets/optical_receipt_overlay.dart';
import 'package:money_tracker/models/ai_chat.dart';
import 'package:money_tracker/models/chart_data.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/providers/analysis_provider.dart';
import 'package:money_tracker/providers/budget_provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/providers/plan_provider.dart';
import 'package:money_tracker/providers/settings_provider.dart';
import 'package:money_tracker/services/receipt_ocr_service.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import '../helpers/fake_hive_service.dart';

class _HangingOcrService implements ReceiptOcrService {
  final Completer<ReceiptOcrResult> completer = Completer<ReceiptOcrResult>();
  bool cancelled = false;

  @override
  void cancel() {
    cancelled = true;
    if (!completer.isCompleted) {
      completer.completeError(const ReceiptOcrCancelled());
    }
  }

  @override
  Future<ReceiptOcrResult> extractReceipt(
    String imagePath, {
    void Function(OcrProcessingUpdate update)? onProgress,
    Future<String?>? precomputedLocalText,
  }) {
    onProgress?.call(
      const OcrProcessingUpdate(stage: OcrProcessingStage.analyzingCloud),
    );
    return completer.future;
  }
}

class _FakeCameraAdapter implements CameraSessionAdapter {
  bool _initialized = false;
  int takePictureCalls = 0;

  @override
  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() async {
    _initialized = true;
  }

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {}

  @override
  Future<String> takePicture() async {
    takePictureCalls++;
    return 'fake_receipt.jpg';
  }

  @override
  Widget buildPreview() {
    return const ColoredBox(
      key: Key('fake_camera_preview'),
      color: Color(0xFF1D2230),
    );
  }

  @override
  Future<void> dispose() async {
    _initialized = false;
  }
}

Widget _wrapShell(
  Widget child, {
  bool disableAnimations = false,
  bool largeText = false,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    builder: (context, inner) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
          textScaler:
              largeText ? const TextScaler.linear(2.0) : TextScaler.noScaling,
        ),
        child: inner!,
      );
    },
    home: child,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('Wave 3 — Asisten AI', () {
    testWidgets(
      'AiLoadingView lulus pumpAndSettle saat disableAnimations: true tanpa pending timer',
      (tester) async {
        await tester.pumpWidget(
          _wrapShell(
            const Scaffold(
              body: AiLoadingView(
                prompt: 'Ringkas pengeluaranku minggu ini',
                mode: AiChatMode.thinking,
              ),
            ),
            disableAnimations: true,
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Sedang berpikir mendalam'), findsOneWidget);
        expect(find.byKey(const Key('ai_thinking_timer')), findsOneWidget);

        // Dispose bersih tanpa pending timer.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'AiResultView tampil langsung saat disableAnimations: true dan aman untuk Unicode/emoji panjang di 320x568 + TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const longUnicodeReply =
            'Pengeluaran makanan minggu ini Rp 485.000 🍜☕️ — naik 12% dari pekan lalu. '
            'Coba batasi jajan sore maksimal Rp 25.000/hari agar target dana darurat tetap aman 🎯✨.';

        const result = AiChatSuccess(
          reply: longUnicodeReply,
          insightCard: AiInsightCard(
            title: 'Ringkasan Pekan Ini',
            value: 'Rp 485.000',
            rows: <AiInsightRow>[
              AiInsightRow(label: 'Sisa jatah harian', value: 'Rp 85.000'),
              AiInsightRow(label: 'Kategori terbesar', value: 'Makanan'),
            ],
          ),
          suggestedActions: <AiSuggestedAction>[
            AiSuggestedAction(
              id: 'copy',
              type: AiSuggestedActionType.copy,
              label: 'Salin',
            ),
            AiSuggestedAction(
              id: 'stats',
              type: AiSuggestedActionType.openStatistics,
              label: 'Lihat Statistik',
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapShell(
            Scaffold(
              body: AiResultView(
                prompt: 'Bagaimana pengeluaranku?',
                result: result,
                mode: AiChatMode.fast,
                animateReply: true,
                replySequence: 1,
                onCopy: (_) async {},
                onRegenerate: () {},
                onOpenStatistics: () {},
              ),
            ),
            disableAnimations: true,
            largeText: true,
          ),
        );

        // Langsung tampil penuh pada frame pertama saat disableAnimations: true.
        expect(find.text(longUnicodeReply), findsOneWidget);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 3 — OCR Kamera & Optimasi CPU/Blur', () {
    testWidgets(
      'OpticalReceiptOverlay lulus pumpAndSettle saat disableAnimations: true',
      (tester) async {
        const preview = ReceiptOcrPreview(
          rawText: 'TOTAL Rp 48.500',
          imageWidth: 1000,
          imageHeight: 1500,
          boxes: <OcrDetectedBox>[
            OcrDetectedBox(
              normalizedRect: Rect.fromLTRB(0.1, 0.7, 0.9, 0.8),
              isMonetaryCandidate: true,
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapShell(
            const Scaffold(
              body: SizedBox(
                width: 300,
                height: 360,
                child: OpticalReceiptOverlay(preview: preview),
              ),
            ),
            disableAnimations: true,
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(OpticalReceiptOverlay), findsOneWidget);
      },
    );

    testWidgets(
      'ScanReceiptScreen stopwatch tidak menyisakan pending timer saat dispose di tengah proses scan',
      (tester) async {
        final ocrService = _HangingOcrService();
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ReceiptOcrService>.value(value: ocrService),
              ChangeNotifierProvider<SettingsProvider>.value(value: settings),
            ],
            child: _wrapShell(
              ScanReceiptScreen(
                initialImagePath: 'non_existent_receipt.jpg',
                previewExtractor: (_) async => null,
              ),
              disableAnimations: true,
            ),
          ),
        );

        // Biarkan postFrameCallback & stopwatch berjalan beberapa tick.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byKey(const Key('ocr_elapsed_text')), findsOneWidget);

        // Dispose layar secara tiba-tiba saat OCR masih berjalan.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 200));

        expect(ocrService.cancelled, isTrue);
      },
    );

    testWidgets(
      'CustomCameraScreen tidak memakai BackdropFilter di atas live preview dan shutter memakai TactilePress',
      (tester) async {
        final hive = FakeHiveService();
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<SettingsProvider>.value(
            value: settings,
            child: _wrapShell(
              CustomCameraScreen(
                requestCameraPermission: () async => PermissionStatus.granted,
                adapterFactory: _FakeCameraAdapter.new,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byKey(const Key('fake_camera_preview')), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byKey(const Key('camera_shutter_btn')), findsOneWidget);
        expect(
          tester.widget(find.byKey(const Key('camera_shutter_btn'))),
          isA<TactilePress>(),
        );
      },
    );

    testWidgets(
      'ReceiptPreviewCropScreen memutar mulus dengan AnimatedRotation tanpa mundur saat 360 derajat',
      (tester) async {
        await tester.pumpWidget(
          _wrapShell(
            ReceiptPreviewCropScreen(
              imagePath: 'dummy_receipt.jpg',
              fromCamera: false,
              previewImageBuilder:
                  (_) => const ColoredBox(color: Color(0xFF2B3142)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        AnimatedRotation readRotation() => tester.widget<AnimatedRotation>(
          find.byKey(const Key('preview_animated_rotation')),
        );

        expect(readRotation().turns, 0.0);

        for (var step = 1; step <= 4; step++) {
          await tester.tap(find.byKey(const Key('preview_rotate_btn')));
          await tester.pumpAndSettle();
          expect(readRotation().turns, step * 0.25);
        }

        await tester.tap(find.byKey(const Key('preview_reset_btn')));
        await tester.pumpAndSettle();
        expect(readRotation().turns, 0.0);
      },
    );
  });

  group('Wave 3 — Grafik & Laporan Statistik', () {
    final sampleExpenses = <Expense>[
      Expense(
        id: 'e1',
        title: 'Makan Siang',
        amount: 45000,
        date: DateTime(2026, 3, 5),
        category: 'Makanan',
        type: 'expense',
      ),
      Expense(
        id: 'e2',
        title: 'Gaji Bulanan',
        amount: 5000000,
        date: DateTime(2026, 3, 1),
        category: 'Gaji',
        type: 'income',
      ),
    ];

    final sampleYearly = <YearlyChartData>[
      YearlyChartData(
        month: 'Jan',
        expense: 1200000,
        income: 4000000,
        monthIndex: 1,
      ),
      YearlyChartData(
        month: 'Feb',
        expense: 1500000,
        income: 4200000,
        monthIndex: 2,
      ),
    ];

    testWidgets(
      'Seluruh 4 grafik Syncfusion memakai 450ms normal dan 0ms saat disableAnimations: true',
      (tester) async {
        Future<void> verifyDurations({
          required bool disableAnimations,
          required double expectedMs,
        }) async {
          await tester.pumpWidget(
            _wrapShell(
              Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(
                        width: 160,
                        height: 160,
                        child: ExpenseChart(
                          totalAmount: 45000,
                          chartData: [
                            ChartData('Makanan', 45000, AppTheme.deepInk),
                          ],
                          period: 'Maret 2026',
                        ),
                      ),
                      YearlyBarChart(data: sampleYearly),
                      CashFlowChart(data: sampleYearly),
                    ],
                  ),
                ),
              ),
              disableAnimations: disableAnimations,
            ),
          );
          await tester.pumpAndSettle();

          final circular = tester.widget<SfCircularChart>(
            find.byType(SfCircularChart),
          );
          expect(circular.series.first.animationDuration, expectedMs);

          final cartesians =
              tester
                  .widgetList<SfCartesianChart>(find.byType(SfCartesianChart))
                  .toList();
          expect(cartesians.length, 2);
          for (final chart in cartesians) {
            for (final series in chart.series) {
              expect(series.animationDuration, expectedMs);
            }
          }

          await tester.pumpWidget(
            _wrapShell(
              MonthlyReportDetailScreen(
                month: 3,
                year: 2026,
                expenses: sampleExpenses,
              ),
              disableAnimations: disableAnimations,
            ),
          );
          await tester.pumpAndSettle();

          final detailCartesian = tester.widget<SfCartesianChart>(
            find.byType(SfCartesianChart),
          );
          for (final series in detailCartesian.series) {
            expect(series.animationDuration, expectedMs);
          }
        }

        await verifyDurations(disableAnimations: false, expectedMs: 450.0);
        await verifyDurations(disableAnimations: true, expectedMs: 0.0);
      },
    );

    testWidgets(
      'MonthlyReportScreen toggle Pemasukan/Pengeluaran dan tab Bulanan/Tahunan aman di 320x568 + TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final hive = FakeHiveService();
        for (final exp in sampleExpenses) {
          await hive.addExpense(exp);
        }
        final settings = SettingsProvider(
          hiveService: hive,
          notificationPermissionCheck: () async => true,
        );
        final expenseProvider = ExpenseProvider(hiveService: hive);
        final analysisProvider = AnalysisProvider(
          expenseProvider: expenseProvider,
        );
        final budgetProvider = BudgetProvider(
          hiveService: hive,
          expenseProvider: expenseProvider,
        );
        final planProvider = PlanProvider(hiveService: hive);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<SettingsProvider>.value(value: settings),
              ChangeNotifierProvider<ExpenseProvider>.value(
                value: expenseProvider,
              ),
              ChangeNotifierProvider<AnalysisProvider>.value(
                value: analysisProvider,
              ),
              ChangeNotifierProvider<BudgetProvider>.value(
                value: budgetProvider,
              ),
              ChangeNotifierProvider<PlanProvider>.value(value: planProvider),
            ],
            child: _wrapShell(
              const MonthlyReportScreen(),
              disableAnimations: true,
              largeText: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Toggle mode Pengeluaran -> Pemasukan pada MonthlyDonutCard.
        final toggleFinder = find.byKey(const Key('donut_mode_toggle'));
        await tester.ensureVisible(toggleFinder);
        await tester.pumpAndSettle();
        await tester.tap(toggleFinder);
        await tester.pumpAndSettle();
        expect(find.text('Kategori Pemasukan'), findsOneWidget);

        // Pindah ke tab Tahunan.
        await tester.tap(find.text('Tahunan'));
        await tester.pumpAndSettle();
        expect(find.text('Surplus 6 Bulan Terakhir'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
