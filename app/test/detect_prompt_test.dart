import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/features/detect/detect_prompt.dart';

import 'support.dart';

void main() {
  testWidgets('detection is a small popup; "Şimdi değil" asks only once', (
    tester,
  ) async {
    final prefs = await prefsWith({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showDetectPrompt(context, ref),
                  child: const Text('aç'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Bilgisayarının notunu görelim mi?'), findsOneWidget);
    expect(find.text('Bakalım'), findsOneWidget);

    await tester.tap(find.text('Şimdi değil'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(prefs.getBool('detect.asked'), isTrue);
  });
}
