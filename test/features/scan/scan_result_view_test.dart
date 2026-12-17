import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/scan/widgets/scan_result_view.dart';
import 'package:money_tracker/models/receipt_ocr_result.dart';
import 'package:money_tracker/themes/app_theme.dart';

ReceiptOcrResult _gatewayResult() => ReceiptOcrResult(
  source: ReceiptOcrSource.gateway,
  merchant: 'Indomaret',
  date: DateTime(2026, 12, 6),
  total: 47500,
  category: 'Belanja',
  confidence: 'high',
  items: const [
    ReceiptOcrItem(name: 'Susu', qty: 1, price: 25000),
    ReceiptOcrItem(name: 'Roti', qty: 2, price: 11250),
  ],
);

ReceiptOcrResult _localResult() => const ReceiptOcrResult(
  source: ReceiptOcrSource.local,
  merchant: 'Warung Bu Ani',
  total: 20000,
  rawOcrText: 'TOTAL 20.000\nTUNAI 50.000',
  fallbackReason: 'Mode offline/lokal',
);

Widget _buildResult(
  ReceiptOcrResult result, {
  double textScale = 1.0,
  String? errorMessage,
}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ScanResultView(
            image: null,
            result: result,
            errorMessage: errorMessage,
            detectedTotal: result.total,
            onAmountEdited: (_) {},
            onProceed: (_) {},
            onRescan: () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('mode gateway menampilkan data terstruktur tanpa teks OCR', (
    tester,
  ) async {
    await tester.pumpWidget(_buildResult(_gatewayResult()));
    await tester.pumpAndSettle();

    expect(find.text('Indomaret'), findsOneWidget);
    expect(find.textContaining('47.500'), findsOneWidget);
    expect(find.text('Belanja'), findsWidgets);
    expect(find.textContaining('6 Desember 2026'), findsOneWidget);
    expect(find.text('Susu'), findsOneWidget);
    expect(find.text('Roti'), findsOneWidget);
    expect(find.text('Teks OCR Mentah'), findsNothing);
  });

  testWidgets('mode lokal menampilkan fallback dan accordion teks OCR', (
    tester,
  ) async {
    await tester.pumpWidget(_buildResult(_localResult()));
    await tester.pumpAndSettle();

    expect(find.text('Mode offline/lokal'), findsOneWidget);
    expect(find.text('Teks OCR Mentah'), findsOneWidget);

    await tester.tap(find.text('Teks OCR Mentah'));
    await tester.pumpAndSettle();

    expect(find.textContaining('TOTAL 20.000'), findsOneWidget);
  });

  testWidgets('tidak overflow di layar 320px dengan TextScaler 2.0', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final result = ReceiptOcrResult(
      source: ReceiptOcrSource.local,
      merchant: 'Toko Sembako Lengkap dan Murah Sekali',
      date: DateTime(2026, 12, 6),
      total: 1234567,
      category: 'Transportasi',
      confidence: 'medium',
      items: const [
        ReceiptOcrItem(
          name: 'Minyak Goreng Kemasan Dua Liter',
          qty: 12,
          price: 11250,
        ),
      ],
      rawOcrText: 'TOTAL 1.234.567',
      fallbackReason: 'Mode offline/lokal',
    );

    await tester.pumpWidget(_buildResult(result, textScale: 2.0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pesan bukan struk aman di 320px + TextScaler 2.0',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const message =
          'Gambar ini tidak terlihat seperti struk belanja atau bukti '
          'pembayaran. Coba foto ulang struk dengan pencahayaan yang jelas.';

      await tester.pumpWidget(
        _buildResult(
          const ReceiptOcrResult(source: ReceiptOcrSource.local),
          textScale: 2.0,
          errorMessage: message,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
