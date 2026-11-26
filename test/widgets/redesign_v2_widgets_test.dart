import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/report/widgets/monthly_spline_card.dart';
import 'package:money_tracker/features/shell/widgets/main_bottom_nav.dart';
import 'package:money_tracker/features/shell/widgets/voice_fab.dart';
import 'package:money_tracker/models/expense.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/themes/app_theme.dart';

Widget _wrap(Widget child, {Size size = const Size(390, 844)}) {
  return MaterialApp(
    theme: ThemeData(useMaterial3: true),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('Chaos Test — Redesign v2 Data-Viz & Shell Widgets', () {
    testWidgets(
      'BudgetArcGauge, RadialGoalRing & PacingProgressBar tahan nilai NaN/negatif/infinity',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BudgetArcGauge(
                  progress: double.nan,
                  pacingProgress: double.infinity,
                  centerValue: 'Rp 0',
                  centerSubtitle: 'sisa 0 hr',
                ),
                SizedBox(height: 12),
                RadialGoalRing(
                  progress: -0.5,
                  color: AppTheme.electricCobalt,
                  label: '0%',
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: 240,
                  child: PacingProgressBar(
                    progress: 2.5,
                    pacingProgress: double.nan,
                    color: AppTheme.electricCobalt,
                  ),
                ),
              ],
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Rp 0'), findsOneWidget);
        expect(find.text('0%'), findsOneWidget);
      },
    );

    testWidgets(
      'SegmentedSplitBar aman saat menerima list kosong atau semua segmen <= 0 / NaN',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedSplitBar(segments: []),
                  SizedBox(height: 12),
                  SegmentedSplitBar(
                    segments: [
                      SplitSegment(
                        value: 0,
                        color: AppTheme.electricCobalt,
                        label: 'A',
                      ),
                      SplitSegment(
                        value: -100,
                        color: AppTheme.deepInk,
                        label: 'B',
                      ),
                      SplitSegment(
                        value: double.nan,
                        color: AppTheme.skyAccent,
                        label: 'C',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VoiceFab menangani tap cepat serta long-press + geser atas untuk batal',
      (tester) async {
        var tapped = false;
        var started = false;
        bool? cancelledResult;
        var sawCancelling = false;

        await tester.pumpWidget(
          _wrap(
            VoiceFab(
              isRecording: false,
              onTap: () => tapped = true,
              onRecordStart: () => started = true,
              onRecordEnd: (c) => cancelledResult = c,
              onCancelStateChanged: (_, cancelling) {
                if (cancelling) sawCancelling = true;
              },
            ),
          ),
        );

        await tester.tap(find.byType(VoiceFab));
        await tester.pumpAndSettle();
        expect(tapped, isTrue);

        final center = tester.getCenter(find.byType(VoiceFab));
        final gesture = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 600));
        expect(started, isTrue);

        await gesture.moveBy(const Offset(0, -100));
        await tester.pump();
        expect(sawCancelling, isTrue);

        await gesture.up();
        await tester.pump();
        expect(cancelledResult, isTrue);
      },
    );

    testWidgets(
      'MainBottomNav merender 4 tab tanpa overflow di layar sempit 320px',
      (tester) async {
        int? selected;
        await tester.pumpWidget(
          _wrap(
            MainBottomNav(
              currentIndex: 0,
              onItemSelected: (idx) => selected = idx,
            ),
            size: const Size(320, 640),
          ),
        );

        expect(tester.takeException(), isNull);
        await tester.tap(find.bySemanticsLabel('Statistik'));
        expect(selected, 1);
        await tester.tap(find.bySemanticsLabel('Rencana'));
        expect(selected, 2);
        await tester.tap(find.bySemanticsLabel('Pengaturan'));
        expect(selected, 3);
      },
    );

    testWidgets(
      'MonthlySplineCard aman pada 0 transaksi dan mengecualikan kategori Tabungan',
      (tester) async {
        final emptyBuckets = MonthlySplineCard.bucketWeeklyExpenses(const []);
        expect(emptyBuckets.length, 4);
        expect(emptyBuckets.every((b) => b.amount == 0), isTrue);

        final mixed = [
          Expense(
            id: '1',
            title: 'Setor',
            amount: 500000,
            date: DateTime(2026, 11, 2),
            category: 'Tabungan',
            type: 'expense',
          ),
          Expense(
            id: '2',
            title: 'Kopi',
            amount: 25000,
            date: DateTime(2026, 11, 16),
            category: 'Makanan',
            type: 'expense',
          ),
        ];
        final buckets = MonthlySplineCard.bucketWeeklyExpenses(mixed);
        expect(buckets[0].amount, 0);
        expect(buckets[2].amount, 25000);

        await tester.pumpWidget(
          _wrap(
            const MonthlySplineCard(
              netFlow: 0,
              expenseTotal: 0,
              expenses: [],
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Belum ada arus kas di periode ini'), findsOneWidget);
      },
    );
  });
}
