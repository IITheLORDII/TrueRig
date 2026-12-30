import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:darbogaz/main.dart';

void main() {
  testWidgets('the bundled fonts list their OFL licences', (tester) async {
    late List<LicenseEntry> entries;
    await tester.runAsync(() async => entries = await fontLicenses().toList());
    expect(entries.map((e) => e.packages.single), ['Inter', 'JetBrains Mono']);
    for (final e in entries) {
      final text = e.paragraphs.map((p) => p.text).join(' ');
      expect(text, contains('SIL Open Font License'.toUpperCase()));
    }
  });

  test('the public description promises no removed feature', () {
    for (final f in ['web/index.html', 'web/manifest.json', 'pubspec.yaml']) {
      expect(File(f).readAsStringSync(), isNot(contains('fiyat')), reason: f);
    }
  });

  test('the Windows tool opens no site by itself', () {
    final script = File('web/detect.ps1').readAsStringSync();
    expect(script, contains(r"[string]$Site = ''"));
    expect(script, isNot(contains('truerig.app')));
    // Windows PowerShell 5.1 cannot sum dictionary keys this way; the tool
    // used to stop here before it made the code.
    expect(script, isNot(contains('Measure-Object -Property')));
  });

  test('the Windows tool runs to the end and prints a readable code', () async {
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      'web/detect.ps1',
      '-Json',
    ]);
    expect(r.exitCode, 0, reason: '${r.stderr}');
    expect(jsonDecode('${r.stdout}'), containsPair('v', 1));
  }, skip: !Platform.isWindows);
}
