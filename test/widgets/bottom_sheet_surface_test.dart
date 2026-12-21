import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/planner/widgets/plan_allocation_editor_sheet.dart';
import 'package:money_tracker/features/planner/widgets/planner_quota_warning_sheet.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/services/financial_planner_engine.dart';
import 'package:money_tracker/shared/widgets/app_glass_sheet.dart';
import 'package:money_tracker/themes/app_theme.dart';

const _input = FinancialPlanCoreInput(
  monthlyIncome: 10000000,
  housingCost: 2000000,
  primaryGoal: PrimaryFinancialGoal.specificTarget,
  customGoalName: 'Laptop',
  customGoalAmount: 12000000,
  customGoalMonths: 12,
);

final _diag = FinancialPlannerEngine.calculateDiagnosis(_input);
final _option = FinancialPlannerEngine.generateStandardPlan(_input).first;

Widget _host({
  required Widget Function(BuildContext context) body,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    builder:
        (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.0),
            disableAnimations: true,
            viewInsets: viewInsets,
            padding: const EdgeInsets.only(bottom: 24),
          ),
          child: widget!,
        ),
    home: Scaffold(body: Builder(builder: body)),
  );
}

Material _expectOpaqueSheetSurface(WidgetTester tester) {
  final surfaceFinder = find.byKey(const Key('app_glass_sheet_surface'));
  expect(surfaceFinder, findsOneWidget);
  final surface = tester.widget<Material>(surfaceFinder);
  expect(surface.color, AppTheme.sheetSurface);
  expect(surface.color!.a, 1.0);
  expect(surface.clipBehavior, Clip.antiAlias);
  expect(
    surface.borderRadius,
    const BorderRadius.vertical(top: Radius.circular(24)),
  );
  expect(find.byKey(const Key('app_glass_sheet_handle')), findsOneWidget);
  return surface;
}

Future<void> _openFromHost(
  WidgetTester tester, {
  required Key buttonKey,
  required void Function(BuildContext ctx) onOpen,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) async {
  tester.view.physicalSize = const Size(320, 760);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _host(
      viewInsets: viewInsets,
      body:
          (ctx) => Center(
            child: ElevatedButton(
              key: buttonKey,
              onPressed: () => onOpen(ctx),
              child: const Text('Buka'),
            ),
          ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(buttonKey));
  await tester.pumpAndSettle();
}

void main() {
  group('Bottom sheet opaque', () {
    testWidgets(
      'AppGlassSheet.show merender permukaan solid opaque, handle, dan barrier gelap di 320px + TextScaler 2.0',
      (tester) async {
        await _openFromHost(
          tester,
          buttonKey: const Key('open_glass_sheet'),
          onOpen:
              (ctx) => AppGlassSheet.show<void>(
                ctx,
                builder:
                    (_) => const AppGlassSheet(
                      child: Text(
                        'Isi Sheet Solid',
                        textAlign: TextAlign.center,
                      ),
                    ),
              ),
        );

        _expectOpaqueSheetSurface(tester);
        expect(find.text('Isi Sheet Solid'), findsOneWidget);
        final barriers =
            tester
                .widgetList<ModalBarrier>(find.byType(ModalBarrier))
                .where((barrier) => barrier.color != null)
                .toList();
        expect(barriers, isNotEmpty);
        expect(barriers.any((barrier) => barrier.color!.a >= 0.4), isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'showPlanAllocationEditorSheet opaque dan bebas overflow di 320px + TextScaler 2.0 dengan keyboard',
      (tester) async {
        await _openFromHost(
          tester,
          buttonKey: const Key('open_editor_sheet'),
          viewInsets: const EdgeInsets.only(bottom: 120),
          onOpen:
              (ctx) => showPlanAllocationEditorSheet(
                ctx,
                option: _option,
                input: _input,
                diagnosis: _diag,
              ),
        );

        _expectOpaqueSheetSurface(tester);
        expect(
          find.byKey(const Key('planner_allocation_editor')),
          findsOneWidget,
        );
        expect(find.text('Ubah Porsi Manual'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'showPlannerQuotaWarningSheet opaque dan bebas overflow di 320px + TextScaler 2.0',
      (tester) async {
        await _openFromHost(
          tester,
          buttonKey: const Key('open_quota_sheet'),
          onOpen:
              (ctx) => showPlannerQuotaWarningSheet(
                ctx,
                isQuotaExhausted: true,
              ),
        );

        _expectOpaqueSheetSurface(tester);
        expect(find.text('Kuota Harian AI Habis'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
