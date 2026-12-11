import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/themes/dark_theme.dart';
import 'package:flutter_app/core/themes/light_theme.dart';

import 'package:flutter_app/core/widgets/buttons/primary_button.dart';

void main() {
  test('Dark theme uses dark brightness', () {
    expect(DarkTheme.theme.brightness, Brightness.dark);
  });

  test('Light theme uses light brightness', () {
    expect(LightTheme.theme.brightness, Brightness.light);
  });

  testWidgets('Primary button handles user interaction', (tester) async {
    bool pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: DarkTheme.theme,
        home: Scaffold(
          body: PrimaryButton(
            text: 'Continue',
            onPressed: () {
              pressed = true;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Continue'));

    expect(pressed, isTrue);
  });

  testWidgets('Loading button prevents repeated actions', (tester) async {
    bool pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            text: 'Continue',
            isLoading: true,
            onPressed: () {
              pressed = true;
            },
          ),
        ),
      ),
    );

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));

    expect(button.onPressed, isNull);
    expect(pressed, isFalse);
  });
}
