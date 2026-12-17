import 'package:flutter_test/flutter_test.dart';
import 'package:griyasoft_absensi/main.dart';

void main() {
  testWidgets('GriyasoftAbsensiApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const GriyasoftAbsensiApp());
    expect(find.byType(GriyasoftAbsensiApp), findsOneWidget);
  });
}
