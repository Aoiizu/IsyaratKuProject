import 'package:flutter_test/flutter_test.dart';
import 'package:isyaratku/main.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Home screen shows and tabs switch', (WidgetTester tester) async {
    await tester.pumpWidget(const IsyaratKuApp());

    // Home screen is shown first.
    expect(find.text('IsyaratKu'), findsOneWidget);
    expect(find.text('Scan a sign'), findsOneWidget);

    // Tap the Learn tab in the bottom bar.
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Learn'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('The 26 letters of the BISINDO alphabet.'),
      findsOneWidget,
    );
  });
}
