import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:darbogaz/core/widgets/app_controls.dart';

import 'support.dart';

/// The bundled fonts, so label widths match the real app.
Future<void> _loadInter() async {
  final loader = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(
      File('assets/fonts/Inter-$w.ttf')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)),
    );
  }
  await loader.load();
}

void main() {
  setUpAll(_loadInter);

  for (final width in [320.0, 375.0]) {
    testWidgets('Ayrıntılar section names are whole at $width', (tester) async {
      await pumpApp(
        tester,
        prefs: await prefsWith({
          'pc.build': ['r5-5600', 'rtx-3060-12'],
        }),
      );
      tester.view.physicalSize = Size(width, 2000);
      await openTab(tester, 'Sonuçlar');
      await tapText(tester, 'Ayrıntıları gör');
      final bar = find.byWidgetPredicate((w) => w is AppSegmented).first;
      final labels = find.descendant(of: bar, matching: find.byType(RichText));
      expect(labels, findsNWidgets(4));
      for (final e in labels.evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        final text = p.text.toPlainText();
        expect(p.didExceedMaxLines, isFalse, reason: text);
        expect(p.overflow, isNot(TextOverflow.ellipsis), reason: text);
        // Never broken in the middle of a word.
        expect(
          p.size.width,
          greaterThanOrEqualTo(p.getMinIntrinsicWidth(double.infinity) - 0.5),
          reason: text,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the selected device is scrolled into sight', (tester) async {
    await pumpApp(
      tester,
      prefs: await prefsWith({
        'device.kind': 'phone',
        'phone.selection': ['pixel-8', 'tensor-g3', '8'],
        'devices.saved':
            '{"phone":{"a":2,"l":['
            '{"n":"Annemin eski telefonu","d":["iphone-13","a15-4gpu","4"]},'
            '{"n":"Babamın iş telefonu","d":["iphone-13","a15-4gpu","4"]},'
            '{"n":"Benim telefonum","d":["pixel-8","tensor-g3","8"]}]}}',
      }),
    );
    await openTab(tester, 'Cihazlarım');
    final chip = tester.getRect(
      find.widgetWithText(ChoiceChip, 'Benim telefonum'),
    );
    final add = tester.getRect(find.widgetWithText(ActionChip, 'Telefon ekle'));
    expect(chip.left, greaterThanOrEqualTo(0));
    expect(chip.right, lessThanOrEqualTo(add.left + 0.5));
  });

  testWidgets('"Telefon ekle" stays visible next to many devices', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: await prefsWith({
        'device.kind': 'phone',
        'phone.selection': ['pixel-8', 'tensor-g3', '8'],
        'devices.saved':
            '{"phone":{"a":0,"l":['
            '{"n":"Birinci telefonum","d":["pixel-8","tensor-g3","8"]},'
            '{"n":"İkinci telefonum","d":["pixel-8","tensor-g3","8"]},'
            '{"n":"Üçüncü telefonum","d":["pixel-8","tensor-g3","8"]}]}}',
      }),
    );
    tester.view.physicalSize = const Size(320, 900);
    await openTab(tester, 'Cihazlarım');
    final add = tester.getRect(find.widgetWithText(ActionChip, 'Telefon ekle'));
    expect(add.left, greaterThanOrEqualTo(0));
    expect(add.right, lessThanOrEqualTo(320));
    expect(
      find.ancestor(
        of: find.text('Telefon ekle'),
        matching: find.byType(ListView),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
