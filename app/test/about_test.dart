import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:darbogaz/features/profile/about_page.dart';

import 'support.dart';

void main() {
  test('the shown version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([\d.]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(kAppVersion, version);
  });

  test('the store is named in plain words', () {
    expect(storeName(web: true), 'Web sitesi');
    expect(
      storeName(web: false, platform: TargetPlatform.android),
      'Google Play',
    );
    expect(storeName(web: false, platform: TargetPlatform.iOS), 'App Store');
  });

  testWidgets('Hakkında is its own page with licences at the bottom', (
    tester,
  ) async {
    await pumpApp(tester);
    await tap(tester, find.byTooltip('Profil ve ayarlar'));
    expect(find.text('Lisansları göster'), findsNothing);
    await tapText(tester, 'Hakkında');

    expect(find.byType(AboutPage), findsOneWidget);
    for (final t in ['Ne işe yarar?', 'Sürüm', kAppVersion, 'Nereden']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text(storeName()), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Licences come last on the page.
    final licences = find.text('Açık kaynak lisansları');
    final version = tester.getTopLeft(find.text(kAppVersion)).dy;
    await tester.ensureVisible(licences);
    expect(tester.getTopLeft(licences).dy, greaterThan(version));
    await tap(tester, licences);
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
