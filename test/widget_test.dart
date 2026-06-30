// This is a basic Flutter widget test.

import 'package:flutter_test/flutter_test.dart';
import 'package:astro_chart/main.dart';

void main() {
  testWidgets('AstroChart smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AstroChartApp());
    expect(find.byType(AstroChartApp), findsOneWidget);
  });
}
