import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tim_pos/ui/welcome_guide.dart';

void main() {
  testWidgets('the guide walks through the steps and closes on the last one', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeGuideScreen()));
    expect(find.text('Welcome to TIM-POS'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('1. Set up your groups'), findsOneWidget);
    for (var i = 0; i < 20 && find.text('Got it, start').evaluate().isEmpty; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Keep it safe'), findsOneWidget);
    expect(find.text('Got it, start'), findsOneWidget);
  });
}
