import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/planner/widgets/planner_follow_up_view.dart';
import 'package:money_tracker/models/financial_plan.dart';
import 'package:money_tracker/themes/app_theme.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    builder:
        (context, widget) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.0),
            disableAnimations: true,
          ),
          child: widget!,
        ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets(
    'follow-up multi-tipe: single, multiple maxSelect, allowOther, helperText, validasi, dan jawaban tersanitasi di 320px + TextScaler 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const questions = <PlannerFollowUpQuestion>[
        PlannerFollowUpQuestion(
          id: 'q1',
          question: 'Pos mana yang paling ingin dikendalikan?',
          options: ['Makanan', 'Belanja'],
          type: 'single_choice',
          allowOther: false,
          helperText: 'Pilih satu pos utama',
          maxSelect: 3,
        ),
        PlannerFollowUpQuestion(
          id: 'q2',
          question: 'Pos yang sering bocor?',
          options: ['Makanan', 'Transportasi', 'Hiburan'],
          type: 'multiple_choice',
          allowOther: true,
          helperText: 'Pilih maksimal dua pos',
          maxSelect: 2,
        ),
        PlannerFollowUpQuestion(
          id: 'q3',
          question: 'Catatan tambahan?',
          type: 'text',
          allowOther: false,
          helperText: 'Tulis singkat saja',
          maxSelect: 3,
        ),
      ];

      var submitted = <PlannerFollowUpAnswer>[];
      await tester.pumpWidget(
        _wrap(
          PlannerFollowUpView(
            questions: questions,
            isSubmitting: false,
            onSubmit: (answers) => submitted = answers,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('planner_helper_q1')), findsOneWidget);
      expect(find.text('Pilih satu pos utama'), findsOneWidget);
      expect(find.byKey(const Key('planner_helper_q2')), findsOneWidget);
      expect(find.byKey(const Key('planner_helper_q3')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('planner_multi_progress_q2')),
          matching: find.text('0 / 2'),
        ),
        findsOneWidget,
      );

      // Validasi jawaban wajib: belum dijawab tidak boleh submit.
      await tester.ensureVisible(
        find.byKey(const Key('planner_generate_personal_button')),
      );
      await tester.tap(find.byKey(const Key('planner_generate_personal_button')));
      await tester.pumpAndSettle();
      expect(submitted, isEmpty);
      expect(
        find.byKey(const Key('planner_followup_validation_error')),
        findsOneWidget,
      );

      // Single choice: tap ulang membatalkan dengan aman.
      await tester.ensureVisible(
        find.byKey(const Key('planner_option_q1_Makanan')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_option_q1_Makanan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_option_q1_Makanan')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('planner_generate_personal_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_generate_personal_button')));
      await tester.pumpAndSettle();
      expect(submitted, isEmpty);
      expect(
        find.byKey(const Key('planner_followup_validation_error')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const Key('planner_option_q1_Makanan')),
      );
      await tester.tap(find.byKey(const Key('planner_option_q1_Makanan')));
      await tester.pumpAndSettle();

      // Multiple choice dengan batas maxSelect.
      await tester.ensureVisible(
        find.byKey(const Key('planner_option_q2_Makanan')),
      );
      await tester.tap(find.byKey(const Key('planner_option_q2_Makanan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('planner_option_q2_Transportasi')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('planner_multi_progress_q2')),
          matching: find.text('2 / 2'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('planner_option_q2_Hiburan')));
      await tester.pumpAndSettle();
      expect(find.text('Maksimal 2 pilihan'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('planner_multi_progress_q2')),
          matching: find.text('2 / 2'),
        ),
        findsOneWidget,
      );

      // allowOther menampilkan TextField dan menyimpan teks bebas.
      await tester.ensureVisible(
        find.byKey(const Key('planner_other_chip_q2')),
      );
      await tester.tap(find.byKey(const Key('planner_other_chip_q2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('planner_other_field_q2')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('planner_other_field_q2')));
      await tester.enterText(
        find.byKey(const Key('planner_other_field_q2')),
        '  jajan   sore  ',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('planner_text_field_q3')));
      await tester.enterText(
        find.byKey(const Key('planner_text_field_q3')),
        '  catatan   penting  ',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('planner_generate_personal_button')),
      );
      await tester.tap(find.byKey(const Key('planner_generate_personal_button')));
      await tester.pumpAndSettle();

      expect(submitted, hasLength(3));
      expect(submitted[0].selectedOption, 'Makanan');
      expect(submitted[0].selectedOptions, ['Makanan']);
      expect(submitted[0].freeText, isEmpty);
      expect(submitted[1].selectedOptions, ['Makanan', 'Transportasi']);
      expect(submitted[1].selectedOption, isNull);
      expect(submitted[1].freeText, 'jajan sore');
      expect(submitted[1].combinedAnswer, 'Makanan · Transportasi · jajan sore');
      expect(submitted[2].selectedOptions, isEmpty);
      expect(submitted[2].freeText, 'catatan penting');
      expect(tester.takeException(), isNull);
    },
  );
}
