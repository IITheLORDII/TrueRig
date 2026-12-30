import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/grade_row.dart';
import 'package:darbogaz/features/builder/part_picker_page.dart';

import 'support.dart';

final _catalog = PartCatalog.seed();

class _Fixed extends BuildController {
  _Fixed(this.ids);

  final List<String> ids;

  @override
  PcBuild build() =>
      ids.fold(const PcBuild(), (b, id) => b.withPart(_catalog.byId(id)!));
}

BuildController Function() _pc(List<String> ids) =>
    () => _Fixed(ids);

void main() {
  test(
    'overall grade: never "Çok iyi" over a weak subject or weaker games',
    () {
      expect(overallGrade([Grade.great, Grade.weak, Grade.ok]), Grade.ok);
      expect(overallGrade([Grade.great, Grade.great, Grade.weak]), Grade.ok);
      expect(overallGrade([Grade.ok, Grade.great, Grade.great]), Grade.ok);
      expect(overallGrade([Grade.weak, Grade.great, Grade.great]), Grade.ok);
      expect(overallGrade([Grade.great, Grade.ok, Grade.great]), Grade.great);
      expect(overallGrade([Grade.great, Grade.weak, Grade.weak]), Grade.weak);
      expect(overallGrade([Grade.great, Grade.weak]), Grade.weak);
      expect(overallGrade([Grade.great]), Grade.great);
    },
  );

  testWidgets('Ana Sayfa and Sonuçlar give the same overall grade', (
    tester,
  ) async {
    // The processor holds the card back, yet every subject is fine.
    await pumpApp(tester, build: _pc(['r5-5600', 'rtx-4090']));
    final hint = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.startsWith('PC · '));
    await tapText(tester, 'Cihazım iyi mi?');
    final grades = [
      for (final r in tester.widgetList<GradeRow>(find.byType(GradeRow)))
        r.grade,
    ];
    expect(grades, hasLength(3));
    final overall = overallGrade(grades);
    expect(hint, 'PC · ${overall.word}');
    expect(find.text('Genel: ${overall.word}'), findsOneWidget);
  });

  testWidgets('parts that do not fit: one verdict, every reason, no grades', (
    tester,
  ) async {
    // Wrong socket, wrong memory type, card too long for the case.
    await pumpApp(
      tester,
      build: _pc([
        'r5-5600',
        'rtx-4090',
        'msi-b650-tomahawk',
        'kingston-ddr4-3200-32',
      ]),
    );
    expect(find.text('PC · Parçalar uymuyor'), findsOneWidget);
    await openTab(tester, 'Cihazlarım');
    expect(find.textContaining('(2 sorun)'), findsOneWidget);
    await openTab(tester, 'Sonuçlar');
    expect(find.text('Bu parçalar birlikte çalışmaz'), findsOneWidget);
    expect(find.byType(BulletRow), findsNWidgets(2));
    expect(find.byType(GradeRow), findsNothing);
    expect(find.text('Notların'), findsNothing);
    expect(find.text('İşlemcin ekran kartını yavaşlatıyor'), findsNothing);
  });

  testWidgets('only a processor: asks for the graphics card', (tester) async {
    await pumpApp(tester, build: _pc(['r5-5600']));
    expect(find.text('Ekran kartını da seç'), findsOneWidget); // home hint
    await tapText(tester, 'Cihazım iyi mi?');
    expect(find.text('Bilgisayarımı ekle'), findsNothing);
    await tapText(tester, 'Ekran kartını da seç');
    expect(
      tester.widget<PartPickerPage>(find.byType(PartPickerPage)).category,
      PartCategory.gpu,
    );
  });

  testWidgets('a missing graphics card is not called a mismatch', (
    tester,
  ) async {
    await pumpApp(tester, build: _pc(['r5-5600'])); // no built-in graphics
    await openTab(tester, 'Cihazlarım');
    expect(find.textContaining('uymuyor'), findsNothing);
    expect(find.textContaining('Uyumsuz'), findsNothing);
  });
}
