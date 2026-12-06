import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/brand/truerig_logo.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/saved_devices.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/theme/tokens.dart';
import 'package:darbogaz/core/widgets/app_controls.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/details.dart';
import 'package:darbogaz/core/widgets/flow.dart';
import 'package:darbogaz/core/widgets/page_nav.dart';
import 'package:darbogaz/features/builder/prebuilt_picker_page.dart';
import 'package:darbogaz/features/compare/compare_metrics.dart';
import 'package:darbogaz/features/compare/compare_table.dart';
import 'package:darbogaz/features/compare/compare_widgets.dart';

/// Everything needed to draw one comparison.
typedef _Comparison = ({
  String? mine,
  String? mineQuery,
  String? other,
  String? otherQuery,
  List<CompareSection>? sections,
});

/// "Karşılaştır": one of the user's devices vs another of the same kind.
class ComparePage extends ConsumerStatefulWidget {
  const ComparePage({super.key});

  @override
  ConsumerState<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends ConsumerState<ComparePage> {
  /// Own device-type choice; starts at the active device.
  DeviceKind? _kind;

  /// Which saved device is "Benim" per kind (null = the active one).
  final Map<DeviceKind, int> _mine = {};

  /// Left side picked from the catalog instead of the user's own device
  /// (someone without a computer yet can still compare two).
  PickedSystem? _leftPc;
  Phone? _leftPhone;
  Watch? _leftWatch;

  PickedSystem? _otherPc;

  /// Hide rows where both sides are equal.
  bool _onlyDiff = false;
  Phone? _otherPhone;
  Watch? _otherWatch;

  SavedDevice? _mineDevice(DeviceKind k) {
    final saved = ref.watch(savedDevicesProvider);
    final list = saved.of(k);
    if (list.isEmpty) return null;
    final i = (_mine[k] ?? saved.activeIndex(k)).clamp(0, list.length - 1);
    final d = list[i];
    return d.isEmpty ? null : d;
  }

  bool _leftPicked(DeviceKind k) => switch (k) {
    DeviceKind.pc => _leftPc != null,
    DeviceKind.phone => _leftPhone != null,
    DeviceKind.watch => _leftWatch != null,
  };

  /// Left side: one of my saved devices, or any other device.
  Future<void> _chooseLeft(DeviceKind k) async {
    final saved = ref.read(savedDevicesProvider);
    final ctl = ref.read(savedDevicesProvider.notifier);
    final list = saved.of(k);
    final mine = [
      for (var i = 0; i < list.length; i++)
        if (!list[i].isEmpty) i,
    ];
    const other = -1;
    final picked = mine.isEmpty
        ? other
        : await showOptionSheet<int>(
            context: context,
            title: 'Neyi karşılaştıralım?',
            options: [...mine, other],
            labelOf: (i) => i == other
                ? 'Başka bir ${_kindWord(k)} seç'
                : '${_myWord(k)}: ${ctl.labelOf(k, i)}',
            selected: _leftPicked(k)
                ? other
                : (_mine[k] ?? saved.activeIndex(k)),
          );
    if (!mounted || picked == null) return;
    if (picked != other) {
      setState(() {
        _mine[k] = picked;
        switch (k) {
          case DeviceKind.pc:
            _leftPc = null;
          case DeviceKind.phone:
            _leftPhone = null;
          case DeviceKind.watch:
            _leftWatch = null;
        }
      });
      return;
    }
    switch (k) {
      case DeviceKind.pc:
        final pc = await _pickPc();
        if (pc != null) setState(() => _leftPc = pc);
      case DeviceKind.phone:
        final p = await _pickPhone();
        if (p != null) setState(() => _leftPhone = p);
      case DeviceKind.watch:
        final w = await _pickWatch();
        if (w != null) setState(() => _leftWatch = w);
    }
  }

  /// Right side: always any device.
  Future<void> _chooseOther(DeviceKind k) async {
    switch (k) {
      case DeviceKind.pc:
        final pc = await _pickPc();
        if (pc != null) setState(() => _otherPc = pc);
      case DeviceKind.phone:
        final p = await _pickPhone();
        if (p != null) setState(() => _otherPhone = p);
      case DeviceKind.watch:
        final w = await _pickWatch();
        if (w != null) setState(() => _otherWatch = w);
    }
  }

  static String _myWord(DeviceKind k) => switch (k) {
    DeviceKind.pc => 'Benim bilgisayarım',
    DeviceKind.phone => 'Benim telefonum',
    DeviceKind.watch => 'Benim saatim',
  };

  static String _kindWord(DeviceKind k) => switch (k) {
    DeviceKind.pc => 'bilgisayar',
    DeviceKind.phone => 'telefon',
    DeviceKind.watch => 'saat',
  };

  Future<PickedSystem?> _pickPc() async {
    final how = await showOptionSheet<String>(
      context: context,
      title: 'Hangi bilgisayar?',
      options: const ['prebuilt', 'parts'],
      labelOf: (o) => o == 'prebuilt'
          ? 'Hazır sistem ya da ilan başlığı'
          : 'İşlemci ve ekran kartı seç',
    );
    if (!mounted || how == null) return null;
    if (how == 'prebuilt') {
      return context.push<PickedSystem>('/pick/prebuilt?mode=return');
    }
    final cpu = await context.push<Part>('/pick/part/cpu?mode=return&for=none');
    if (!mounted || cpu is! Cpu) return null;
    final gpu = await context.push<Part>('/pick/part/gpu?mode=return&for=none');
    if (!mounted || gpu is! Gpu) return null;
    // Same RAM as the user's PC keeps the comparison about CPU + GPU.
    var build = PcBuild(cpu: cpu, gpu: gpu);
    final ram = ref.read(buildProvider).ram;
    if (ram != null) build = build.withPart(ram);
    return PickedSystem(
      label: '${cpu.model} + ${gpu.model}',
      build: build,
      isLaptop: false,
    );
  }

  Future<Phone?> _pickPhone() => context.push<Phone>('/pick/phone?mode=compare');

  Future<Watch?> _pickWatch() => context.push<Watch>('/pick/watch?mode=return');

  @override
  Widget build(BuildContext context) {
    final DeviceKind kind = _kind ?? ref.watch(activeDeviceProvider);
    final c = switch (kind) {
      DeviceKind.pc => _pc(),
      DeviceKind.phone => _phone(),
      DeviceKind.watch => _watch(),
    };
    final sections = c.sections;

    return Scaffold(
      bottomNavigationBar: const InnerNavBar(),
      appBar: AppBar(
        leading: const PageBackButton(),
        title: const BrandTitle('Karşılaştır'),
      ),
      body: ListView(
        padding: Insets.page,
        children: [
          AppSegmented<DeviceKind>(
            values: DeviceKind.values,
            selected: kind,
            labelOf: (k) => k.label,
            onChanged: (k) => setState(() => _kind = k),
          ),
          const SizedBox(height: Space.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SideCard(
                  caption: _leftPicked(kind) ? 'Birinci' : 'Benim',
                  name: c.mine ?? 'Cihaz seç',
                  color: CompareColors.mine(context),
                  highlight: c.mine == null,
                  onTap: () => _chooseLeft(kind),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xs,
                  Space.xl,
                  Space.xs,
                  0,
                ),
                child: Icon(
                  Icons.compare_arrows_rounded,
                  color: context.palette.muted,
                ),
              ),
              Expanded(
                child: SideCard(
                  caption: 'Karşılaştırılan',
                  name: c.other ?? 'Cihaz seç',
                  color: CompareColors.other(context),
                  highlight: c.other == null,
                  onTap: () => _chooseOther(kind),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          if (sections == null)
            StatView.empty(
              icon: Icons.compare_arrows_rounded,
              message: c.mine == null
                  ? 'Kendi cihazını ya da istediğin bir cihazı seç, sonra '
                        'karşılaştıracağın cihazı seç.'
                  : 'Karşılaştıracağın cihazı seç. Kim hangi konuda önde, '
                        'burada yan yana görünür.',
              actionLabel: 'Cihaz seç',
              onAction: c.mine == null
                  ? () => _chooseLeft(kind)
                  : () => _chooseOther(kind),
            )
          else ...[
            VerdictCard(
              mine: c.mine!,
              other: c.other!,
              wins: countWins(sections),
              highlights: topDifferences(sections),
            ),
            const SizedBox(height: Space.s),
            PriceCompareCard(
              mine: c.mine!,
              mineQuery: c.mineQuery,
              other: c.other!,
              otherQuery: c.otherQuery,
            ),
            const SizedBox(height: Space.cardGap),
            // Every number side by side, for the curious.
            MoreDetails(
              key: ValueKey('compare-details-${kind.name}'),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sadece farkları göster'),
                  value: _onlyDiff,
                  onChanged: (v) => setState(() => _onlyDiff = v),
                ),
                for (final s in _visible(sections)) ...[
                  CompareTable(section: s, mine: c.mine!, other: c.other!),
                  const SizedBox(height: Space.s),
                ],
                const AccuracyNote(),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<CompareSection> _visible(List<CompareSection> sections) {
    if (!_onlyDiff) return sections;
    return [
      for (final s in sections)
        if (s.rows.where((r) => r.winner != 0).toList() case final rows
            when rows.isNotEmpty)
          CompareSection(s.title, rows),
    ];
  }

  /// Product name used for the store search ("Casper Excalibur G770").
  static String _systemQuery(String label) => label.split(' · ').first;

  _Comparison _pc() {
    final catalog = ref.watch(catalogProvider);
    final left = _leftPc;
    final saved = left != null ? null : _mineDevice(DeviceKind.pc);
    final mine = left?.build ?? (saved == null ? null : pcBuildOf(saved, catalog));
    final settings = ref.watch(analysisSettingsProvider);
    final hasMine = mine != null && mine.cpu != null && mine.gpu != null;
    final other = _otherPc;
    bool isSystem(PickedSystem p) => !p.label.contains(' + ');
    final prebuiltLabel = left != null
        ? (isSystem(left) ? left.label : null)
        : (saved != null && saved.data[0].isNotEmpty ? saved.data[0] : null);
    final mineLabel = !hasMine
        ? null
        : (left?.label ??
              saved!.name ??
              prebuiltLabel ??
              '${mine.cpu!.model} + ${mine.gpu!.model}');

    /// Ready-made systems are searched by name; hand-picked builds by GPU.
    String? query(String? prebuilt, PcBuild? b) =>
        prebuilt != null ? _systemQuery(prebuilt) : b?.gpu?.model;

    final otherIsSystem = other != null && isSystem(other);
    return (
      mine: mineLabel,
      mineQuery: hasMine ? query(prebuiltLabel, mine) : null,
      other: other?.label,
      otherQuery: other == null
          ? null
          : query(otherIsSystem ? other.label : null, other.build),
      sections: hasMine && other != null
          ? comparePcs(
              mine,
              other.build,
              resolution: settings.resolution,
              preset: settings.preset,
            )
          : null,
    );
  }

  _Comparison _phone() {
    final catalog = ref.watch(mobileCatalogProvider);
    PhoneSpec specOf(Phone p) => PhoneSpec(
      phone: p,
      soc: catalog.soc(p.socId)!,
      ramGb: p.defaultRamGb,
    );
    final left = _leftPhone;
    final saved = left != null ? null : _mineDevice(DeviceKind.phone);
    final mine = left != null
        ? specOf(left)
        : (saved == null ? null : phoneSpecOf(saved, catalog));
    final other = _otherPhone;
    final otherSpec = other == null ? null : specOf(other);
    return (
      mine: mine?.phone.displayName,
      mineQuery: mine?.phone.displayName,
      other: other?.displayName,
      otherQuery: other?.displayName,
      sections: mine != null && otherSpec != null
          ? comparePhones(mine, otherSpec, currentYear: DateTime.now().year)
          : null,
    );
  }

  _Comparison _watch() {
    final catalog = ref.watch(mobileCatalogProvider);
    final saved = _mineDevice(DeviceKind.watch);
    final mineWatch =
        _leftWatch ?? (saved == null ? null : watchOf(saved, catalog));
    final pairedId = saved != null && saved.data.length > 1
        ? saved.data[1]
        : '';
    final phone = pairedId.isNotEmpty
        ? catalog.phone(pairedId)
        : ref.watch(phoneSpecProvider)?.phone;
    const compat = WatchCompatibility();
    final mine = mineWatch == null ? null : compat.check(mineWatch, phone);
    final other = _otherWatch;
    // Judge the other watch against the same phone as the user's watch.
    final otherReport = other == null ? null : compat.check(other, phone);
    return (
      mine: mineWatch?.displayName,
      mineQuery: mineWatch?.displayName,
      other: other?.displayName,
      otherQuery: other?.displayName,
      sections: mine != null && otherReport != null
          ? compareWatches(mine, otherReport)
          : null,
    );
  }
}
