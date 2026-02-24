// Smoke test: verify the app widget tree builds without throwing.
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/main.dart';

void main() {
  testWidgets('App renders loading screen without crashing',
      (WidgetTester tester) async {
    await tester.pumpWidget(const QuranApp());
    // The loader screen should be present on first frame.
    expect(find.text('Quran Lessons'), findsOneWidget);
  });
}
