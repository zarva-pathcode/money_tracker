import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/shell/widgets/fade_indexed_stack.dart';
import 'package:money_tracker/features/shell/widgets/main_bottom_nav.dart';
import 'package:money_tracker/features/shell/widgets/voice_recording_overlay.dart';
import 'package:money_tracker/features/transaction/widgets/numeric_keyboard.dart';
import 'package:money_tracker/shared/widgets/animated_tap.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/shared/widgets/data_viz_widgets.dart';
import 'package:money_tracker/shared/widgets/rolling_number_text.dart';
import 'package:money_tracker/shared/widgets/staggered_entrance.dart';
import 'package:money_tracker/shared/widgets/tactile_press.dart';
import 'package:money_tracker/themes/app_motion.dart';
import 'package:money_tracker/themes/app_theme.dart';

Widget _wrap(
  Widget child, {
  bool disableAnimations = false,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    builder: (context, widget) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: widget!,
      );
    },
    home: Scaffold(body: child),
  );
}

void main() {
  group('AppMotion & PageTransitionsTheme', () {
    test('pageTransitionsTheme mempertahankan Cupertino untuk iOS & macOS', () {
      final builders = AppMotion.pageTransitionsTheme.builders;
      expect(
        builders[TargetPlatform.iOS],
        isA<CupertinoPageTransitionsBuilder>(),
      );
      expect(
        builders[TargetPlatform.macOS],
        isA<CupertinoPageTransitionsBuilder>(),
      );
      expect(builders[TargetPlatform.android], isNotNull);
      expect(
        builders[TargetPlatform.android],
        isNot(isA<CupertinoPageTransitionsBuilder>()),
      );
    });

    testWidgets(
      'resolveDuration & resolveChartAnimationMs patuh disableAnimations',
      (tester) async {
        late Duration normalDur;
        late double normalChart;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) {
                normalDur = AppMotion.resolveDuration(
                  context,
                  AppMotion.normal,
                );
                normalChart = AppMotion.resolveChartAnimationMs(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        expect(normalDur, AppMotion.normal);
        expect(normalChart, 450.0);

        late Duration reducedDur;
        late double reducedChart;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) {
                reducedDur = AppMotion.resolveDuration(
                  context,
                  AppMotion.normal,
                );
                reducedChart = AppMotion.resolveChartAnimationMs(context);
                return const SizedBox.shrink();
              },
            ),
            disableAnimations: true,
          ),
        );
        expect(reducedDur, Duration.zero);
        expect(reducedChart, 0.0);
      },
    );

    testWidgets('SharedAxisPageRoute & FadeThroughPageRoute settle bersih', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder:
                (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed:
                          () => Navigator.of(context).push(
                            SharedAxisPageRoute<void>(
                              builder: (_) => const Scaffold(body: Text('Halaman SharedAxis')),
                            ),
                          ),
                      child: const Text('Buka SharedAxis'),
                    ),
                    ElevatedButton(
                      onPressed:
                          () => Navigator.of(context).push(
                            FadeThroughPageRoute<void>(
                              builder: (_) => const Scaffold(body: Text('Halaman FadeThrough')),
                            ),
                          ),
                      child: const Text('Buka FadeThrough'),
                    ),
                  ],
                ),
          ),
        ),
      );

      await tester.tap(find.text('Buka SharedAxis'));
      await tester.pumpAndSettle();
      expect(find.text('Halaman SharedAxis'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka FadeThrough'));
      await tester.pumpAndSettle();
      expect(find.text('Halaman FadeThrough'), findsOneWidget);
    });
  });

  group('TactilePress & AnimatedTap', () {
    testWidgets('tap memicu aksi, drag-cancel membatalkan tanpa memicu onTap', (
      tester,
    ) async {
      int tapCount = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: TactilePress(
              onTap: () => tapCount++,
              child: const SizedBox(
                width: 120,
                height: 48,
                child: Center(child: Text('Tekan')),
              ),
            ),
          ),
        ),
      );

      // Drag keluar area tombol -> tidak boleh memicu onTap
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Tekan')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(const Offset(0, 120));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tapCount, 0);

      // Tap normal -> memicu onTap
      await tester.tap(find.text('Tekan'));
      await tester.pumpAndSettle();
      expect(tapCount, 1);
    });

    testWidgets('AnimatedTap tetap kompatibel dengan signature lama', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          AnimatedTap(
            scaleDown: 0.96,
            onTap: () => tapped = true,
            child: const Text('Legacy Tap'),
          ),
        ),
      );
      await tester.tap(find.text('Legacy Tap'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('klik ganda cepat (<300ms) hanya mengeksekusi onTap 1 kali', (
      tester,
    ) async {
      var count = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: TactilePress(
              onTap: () => count++,
              child: const SizedBox(width: 120, height: 48, child: Text('Ganda')),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ganda'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Ganda'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(count, 1);

      // Setelah jeda debounce lewat, tap berikutnya kembali diterima.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Ganda'));
      await tester.pumpAndSettle();
      expect(count, 2);
    });

    testWidgets('NumericKeyboard debounce 0ms: tap beruntun tidak ada yang terlewat', (
      tester,
    ) async {
      final pressed = <String>[];
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 300,
            child: NumericKeyboard(
              onKeyPressed: pressed.add,
              onBackspace: () {},
              onSubmit: () {},
            ),
          ),
        ),
      );

      for (final digit in ['5', '0', '0', '0', '0']) {
        await tester.tap(find.text(digit).first);
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(pressed, ['5', '0', '0', '0', '0']);
      await tester.pumpAndSettle();
    });

    testWidgets('dispose di tengah delayCallbackForFeel tidak memicu pending timer', (
      tester,
    ) async {
      var count = 0;
      await tester.pumpWidget(
        _wrap(
          Center(
            child: TactilePress(
              delayCallbackForFeel: true,
              onTap: () => count++,
              child: const SizedBox(width: 120, height: 48, child: Text('Tunda')),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tunda'));
      await tester.pump(const Duration(milliseconds: 10));
      expect(count, 0);

      await tester.pumpWidget(_wrap(const SizedBox.shrink()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(count, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('delayCallbackForFeel menunda ~50ms dan 0ms saat disableAnimations', (
      tester,
    ) async {
      var count = 0;
      Widget build(bool reduce) => _wrap(
        Center(
          child: TactilePress(
            delayCallbackForFeel: true,
            debounceDuration: Duration.zero,
            onTap: () => count++,
            child: const SizedBox(width: 120, height: 48, child: Text('Tunda')),
          ),
        ),
        disableAnimations: reduce,
      );

      await tester.pumpWidget(build(false));
      await tester.tap(find.text('Tunda'));
      await tester.pump(const Duration(milliseconds: 20));
      expect(count, 0);
      await tester.pump(const Duration(milliseconds: 60));
      expect(count, 1);

      await tester.pumpWidget(build(true));
      await tester.tap(find.text('Tunda'));
      await tester.pump();
      expect(count, 2);
      await tester.pumpAndSettle();
    });

    testWidgets('rilis membal mikro ~1.025 lalu settle di 1.0', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Center(
            child: TactilePress(
              onTap: () {},
              child: const SizedBox(key: Key('press_box'), width: 120, height: 48),
            ),
          ),
        ),
      );

      double scaleOf() {
        final t = tester.widget<Transform>(
          find.descendant(
            of: find.byType(TactilePress),
            matching: find.byType(Transform),
          ).first,
        );
        return t.transform.storage[0];
      }

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('press_box'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(scaleOf(), closeTo(TactilePress.cardScale, 0.01));

      await gesture.up();
      var peak = 0.0;
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final s = scaleOf();
        if (s > peak) peak = s;
      }
      expect(peak, greaterThan(1.0));
      expect(peak, lessThanOrEqualTo(1.03));
      await tester.pumpAndSettle();
      expect(scaleOf(), closeTo(1.0, 0.001));
    });

    testWidgets(
      'StaggeredEntrance active false->true memicu animasi saat tab tampil',
      (tester) async {
        Widget build(bool active) => _wrap(
          StaggeredEntrance(
            active: active,
            child: const SizedBox(key: Key('stag'), width: 50, height: 50),
          ),
        );

        await tester.pumpWidget(build(false));
        await tester.pump(const Duration(milliseconds: 400));
        final opacityFinder =
            find
                .ancestor(
                  of: find.byKey(const Key('stag')),
                  matching: find.byType(Opacity),
                )
                .first;
        expect(tester.widget<Opacity>(opacityFinder).opacity, 0.0);

        await tester.pumpWidget(build(true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.widget<Opacity>(opacityFinder).opacity, greaterThan(0.0));
        await tester.pumpAndSettle();
        expect(tester.widget<Opacity>(opacityFinder).opacity, 1.0);
      },
    );
  });

  group('RollingNumberText', () {
    testWidgets('menggulir perubahan angka dan mematuhi isMasked + tabularFigures', (
      tester,
    ) async {
      String fmt(num v) => 'Rp ${v.round()}';

      await tester.pumpWidget(
        _wrap(
          RollingNumberText(
            value: 100000,
            formatter: fmt,
            isMasked: false,
          ),
        ),
      );
      // animateOnMount: false -> langsung tampil 100000 di frame pertama
      expect(find.text('Rp 100000'), findsOneWidget);
      final textWidget = tester.widget<Text>(find.text('Rp 100000'));
      expect(textWidget.style?.fontFeatures, AppTheme.tabularFigures);

      // Update nilai -> animasi settle ke nilai baru
      await tester.pumpWidget(
        _wrap(
          RollingNumberText(
            value: 250000,
            formatter: fmt,
            isMasked: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp 250000'), findsOneWidget);

      // Aktifkan mask -> tampil Rp ••••• tanpa angka acak
      await tester.pumpWidget(
        _wrap(
          RollingNumberText(
            value: 250000,
            formatter: fmt,
            isMasked: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp •••••'), findsOneWidget);
    });

    testWidgets(
      'chaos: NaN/Infinity dan nominal besar aman di 320x568 + TextScaler 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _wrap(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RollingNumberText(
                  value: double.nan,
                  formatter: (v) => 'Rp ${v.round()}',
                  style: const TextStyle(fontSize: 38),
                ),
                RollingNumberText(
                  value: 999999999999,
                  formatter: (v) => 'Rp 999.999.999.999',
                  style: const TextStyle(fontSize: 38),
                ),
              ],
            ),
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Rp 0'), findsOneWidget);
        expect(find.text('Rp 999.999.999.999'), findsOneWidget);
      },
    );
  });

  group('StaggeredEntrance', () {
    testWidgets(
      'chaos: index ekstrem ter-cap dan dispose di tengah animasi nol pending timer',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const StaggeredEntrance(
              index: 999,
              child: Text('Item Stagger'),
            ),
          ),
        );
        // Biarkan berjalan sebagian lalu dispose
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpWidget(_wrap(const SizedBox.shrink()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('disableAnimations menampilkan konten instan', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const StaggeredEntrance(
            index: 4,
            child: Text('Instan Reduce Motion'),
          ),
          disableAnimations: true,
        ),
      );
      expect(find.text('Instan Reduce Motion'), findsOneWidget);
      expect(find.byType(FadeTransition), findsNothing);
    });
  });

  group('Shell, Blur Guard, & DataViz Wave 1', () {
    testWidgets('FadeIndexedStack & MainBottomNav aman saat disableAnimations', (
      tester,
    ) async {
      var active = 0;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  Expanded(
                    child: FadeIndexedStack(
                      index: active,
                      children: const [Text('Tab 0'), Text('Tab 1')],
                    ),
                  ),
                  MainBottomNav(
                    currentIndex: active,
                    onItemSelected: (i) => setState(() => active = i),
                  ),
                ],
              );
            },
          ),
          disableAnimations: true,
        ),
      );
      await tester.tap(find.byTooltip('Statistik'));
      await tester.pumpAndSettle();
      expect(find.text('Tab 1'), findsOneWidget);
    });

    testWidgets(
      'VoiceRecordingOverlay partial live maks 2 baris di 320px + scale 2.0',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final controller = AnimationController(
          vsync: tester,
          duration: const Duration(milliseconds: 1000),
          value: 0.5,
        );
        addTearDown(controller.dispose);

        const longPartial =
            'eh tolong catat beli makan siang dua puluh lima ribu ya';

        await tester.pumpWidget(
          _wrap(
            Stack(
              children: [
                VoiceRecordingOverlay(
                  liveText: longPartial,
                  cancelProgress: 0,
                  isCancelling: false,
                  pulseController: controller,
                  onDone: () {},
                ),
              ],
            ),
            disableAnimations: true,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();

        final transcript = tester.widget<Text>(
          find.text('"$longPartial"'),
        );
        expect(transcript.maxLines, 2);
        expect(transcript.overflow, TextOverflow.ellipsis);
        expect(find.byKey(const Key('voice_sound_level')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VoiceRecordingOverlay tidak menggantung pumpAndSettle saat disableAnimations',
      (tester) async {
        final controller = AnimationController(
          vsync: tester,
          duration: const Duration(milliseconds: 1000),
          value: 0.5,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrap(
            Stack(
              children: [
                VoiceRecordingOverlay(
                  liveText: 'Kopi 25rb',
                  cancelProgress: 0,
                  isCancelling: false,
                  pulseController: controller,
                  onDone: () {},
                ),
              ],
            ),
            disableAnimations: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('"Kopi 25rb"'), findsOneWidget);
      },
    );

    testWidgets(
      'AppGlassSheet.animationStyle & DataViz widgets settle bersih dan tahan NaN',
      (tester) async {
        late AnimationStyle style;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) {
                style = AppGlassSheet.animationStyle(context);
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      const BudgetArcGauge(
                        progress: 0.65,
                        pacingProgress: 0.5,
                        centerValue: 'Rp 120rb',
                        centerSubtitle: 'Sisa hari ini',
                      ),
                      const RadialGoalRing(
                        progress: double.nan,
                        color: AppTheme.electricCobalt,
                        label: '0%',
                      ),
                      const PacingProgressBar(
                        progress: 0.72,
                        pacingProgress: 0.4,
                        color: AppTheme.electricCobalt,
                      ),
                      const SegmentedSplitBar(
                        segments: [
                          SplitSegment(
                            value: 60,
                            color: AppTheme.deepInk,
                            label: 'Kas',
                          ),
                          SplitSegment(
                            value: 40,
                            color: AppTheme.electricCobalt,
                            label: 'Tabungan',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(style.duration, AppMotion.sheet);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('pacing_progress_fill')), findsOneWidget);
      },
    );
  });
}
