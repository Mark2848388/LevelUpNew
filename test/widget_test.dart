import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:levelup/theme/app_theme.dart';

void main() {
  testWidgets('LevelUp dark theme renders the base shell', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: Center(child: Text('LevelUp'))),
      ),
    );
    expect(find.text('LevelUp'), findsOneWidget);
    expect(AppTheme.dark.brightness, Brightness.dark);
  });
}
