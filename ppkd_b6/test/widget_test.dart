import 'package:flutter_test/flutter_test.dart';
import 'package:ppkd_b6/main.dart';

void main() {
  testWidgets('shows Absensi splash screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Absensi PPKD Jakarta Pusat'), findsOneWidget);
    expect(find.text('Sistem Informasi Absensi'), findsOneWidget);
  });
}
