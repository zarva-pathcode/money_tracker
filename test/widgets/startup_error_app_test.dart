import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/features/shell/screens/startup_error_app.dart';

void main() {
  testWidgets('StartupErrorApp menampilkan pesan ramah dan tombol Coba Lagi', (
    tester,
  ) async {
    var retries = 0;

    await tester.pumpWidget(
      StartupErrorApp(
        onRetry: () async {
          retries++;
        },
      ),
    );

    expect(find.text('Data belum bisa dibuka'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
    expect(find.textContaining('HiveError'), findsNothing);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();

    expect(retries, 1);
  });
}
