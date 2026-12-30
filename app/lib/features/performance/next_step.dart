import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/grades.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/widgets/common.dart';

const String kNextStepTitle = 'Şimdi ne yapmalıyım?';

/// The one thing to do next with a PC, in plain words.
///
/// [upgrade] is the kind of part the verdict points at: only such a part is
/// ever suggested, so the advice cannot contradict the verdict.
String nextStep({
  required Grade overall,
  required PcBuild build,
  required PartCategory? upgrade,
  required List<GeneralUpgradeOption> options,
}) {
  if (overall == Grade.great) {
    return 'Bir şey yapmana gerek yok. Bilgisayarın işini görüyor.';
  }
  if (isLaptopBuild(build.cpu, build.gpu)) {
    return 'Dizüstünde işlemci ve ekran kartı değişmez. Oyun oynarken şarja '
        'tak ve performans modunu aç.';
  }
  if (build.ram?.moduleCount == 1) {
    return 'Önce aynısından bir RAM daha tak. En kolay adım bu.';
  }
  final best = _mostUseful(options.where((o) => o.part.category == upgrade));
  if (best == null) {
    return 'Şimdilik parça alma. Belirgin fark yaratacak uyumlu bir parça '
        'bulamadık.';
  }
  final psu = best.needsPsuUpgrade
      ? ' Bunun için güç kaynağını da değiştirmen gerekir.'
      : '';
  return 'Parça alacaksan önce şuna bak: ${best.part.displayName}. Oyunlar '
      '${speedUpText(best.gainPercent)}.$psu';
}

/// "tahminen %35 hızlanır"; from double speed on, "yaklaşık 3 kat hızlı
/// çalışır", since nobody reads "%559" as a real number.
String speedUpText(double gainPercent) => gainPercent < 100
    ? 'tahminen %${gainPercent.round()} hızlanır'
    : 'yaklaşık ${(1 + gainPercent / 100).round()} kat hızlı çalışır';

GeneralUpgradeOption? _mostUseful(Iterable<GeneralUpgradeOption> options) =>
    options.fold(
      null,
      (best, o) => best == null || o.gainPercent > best.gainPercent ? o : best,
    );

/// "Şimdi ne yapmalıyım?" for the user's PC.
class NextStepCard extends ConsumerWidget {
  const NextStepCard({super.key, required this.overall, required this.upgrade});

  final Grade overall;
  final PartCategory? upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SectionCard(
    title: kNextStepTitle,
    icon: Icons.lightbulb_rounded,
    child: Text(
      nextStep(
        overall: overall,
        build: ref.watch(buildProvider),
        upgrade: upgrade,
        options: ref.watch(generalAdviceProvider)?.options ?? const [],
      ),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}
