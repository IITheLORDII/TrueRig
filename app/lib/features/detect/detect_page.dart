import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:darbogaz/core/widgets/explain.dart';

import 'package:darbogaz/core/theme/tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perf_engine/perf_engine.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:darbogaz/core/widgets/page_nav.dart';
import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/theme/app_theme.dart';
import 'package:darbogaz/core/widgets/app_controls.dart';
import 'package:darbogaz/core/widgets/buttons.dart';
import 'package:darbogaz/core/widgets/cards.dart';
import 'package:darbogaz/core/widgets/common.dart';
import 'package:darbogaz/core/widgets/part_labels.dart';
import 'package:darbogaz/core/widgets/part_thumb.dart';
import 'package:darbogaz/core/widgets/picker.dart';
import 'package:darbogaz/features/detect/browser_probe.dart';
import 'package:darbogaz/features/detect/detection_controller.dart';
import 'package:darbogaz/core/brand/truerig_logo.dart';

/// Where the Windows helper script is served (next to the web app).
const String kHelperScriptPath = 'detect.ps1';

/// Runs the downloaded helper from the Windows "Run" box. Windows refuses
/// "Run with PowerShell" by default; the bypass covers this one run only.
const String kHelperCommand =
    r'powershell -NoProfile -ExecutionPolicy Bypass -File '
    r'"%USERPROFILE%\Downloads\detect.ps1"';

/// Up to this many possible processors are offered as chips; more open the
/// searchable part picker.
const int _maxCpuChips = 8;

class DetectPage extends ConsumerStatefulWidget {
  const DetectPage({super.key, this.initialCode});

  /// `hw` code from `#/detect?hw=...` (the Windows helper run with an
  /// address of its own).
  final String? initialCode;

  @override
  ConsumerState<DetectPage> createState() => _DetectPageState();
}

class _DetectPageState extends ConsumerState<DetectPage> {
  final _code = TextEditingController();
  String? _error;

  /// Web only: read from this browser, or paste the Windows helper's code.
  _Method _method = _Method.browser;

  @override
  void initState() {
    super.initState();
    _takeCodeFromUrl();
  }

  @override
  void didUpdateWidget(DetectPage old) {
    super.didUpdateWidget(old);
    // A second code opened while the page is already showing a result.
    if (widget.initialCode != old.initialCode) _takeCodeFromUrl();
  }

  void _takeCodeFromUrl() {
    final code = widget.initialCode;
    if (code != null && code.isNotEmpty) {
      // The URL itself is the user's consent: they ran the helper.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _applyCode(code);
        // Keep the hardware code out of the address bar and the history.
        final router = GoRouter.maybeOf(context);
        if (router != null) Router.neglect(context, () => router.go('/detect'));
      });
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _applyCode(String code) {
    final ok = ref.read(detectionProvider.notifier).detectFromCode(code);
    setState(
      () => _error = ok ? null : 'Kod okunamadı. Araçtan yeniden kopyala.',
    );
  }

  void _detectBrowser() {
    final ok = ref.read(detectionProvider.notifier).detectFromBrowser();
    if (!ok) setState(() => _error = 'Bu cihazda tarayıcı algılaması yok.');
  }

  /// Back to the start; after a browser reading, on to the full one.
  void _again() {
    final wasBrowser =
        ref.read(detectionProvider)?.result.report.source == 'browser';
    ref.read(detectionProvider.notifier).clear();
    _code.clear();
    setState(() {
      _error = null;
      _method = wasBrowser ? _Method.windows : _Method.browser;
    });
  }

  void _continue() {
    final hasGpu = ref.read(detectionProvider)?.build.gpu != null;
    ref.read(detectionProvider.notifier).applyToBuild();
    // Bottleneck analysis needs a GPU; otherwise let the user pick one.
    ref.read(activeDeviceProvider.notifier).set(DeviceKind.pc);
    context.go(hasGpu ? '/analysis' : '/devices?kind=pc');
  }

  @override
  Widget build(BuildContext context) {
    final detection = ref.watch(detectionProvider);
    return Scaffold(
      bottomNavigationBar: const InnerNavBar(),
      appBar: AppBar(
        leading: const PageBackButton(),
        title: const BrandTitle('Sistemini Algıla'),
      ),
      body: ListView(
        padding: Insets.page,
        children: [
          if (detection != null)
            _ResultCard(
              state: detection,
              onContinue: _continue,
              onAgain: _again,
            )
          else ...[
            if (kIsWeb) ...[
              AppSegmented<_Method>(
                values: _Method.values,
                selected: _method,
                labelOf: (m) => m.label,
                onChanged: (m) => setState(() {
                  _method = m;
                  _error = null;
                }),
              ),
              const SizedBox(height: Space.cardGap),
            ],
            if (_method == _Method.browser)
              _ConsentCard(onDetect: _detectBrowser)
            else
              _HelperCard(
                controller: _code,
                onApply: () => _applyCode(_code.text),
              ),
            const SizedBox(height: Space.s),
            TertiaryButton(
              label: 'Atla, parçaları kendim seçeceğim',
              onPressed: () => context.go('/devices?kind=pc'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: Space.cardGap),
            Notice(title: _error!, tone: Tone.bad),
          ],
        ],
      ),
    );
  }
}

enum _Method {
  browser('Bu tarayıcıdan'),
  windows('Windows aracı');

  const _Method(this.label);
  final String label;
}

class _ConsentCard extends StatelessWidget {
  const _ConsentCard({required this.onDetect});

  final VoidCallback onDetect;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Donanımını otomatik tanıyalım',
      icon: Icons.radar_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canProbeBrowser) ...[
            const Explain(
              question: 'Neleri okuyorsunuz?',
              icon: Icons.lock_outline_rounded,
              points: [
                'Ekran kartının adı.',
                'İşlemcinin çekirdek sayısı.',
                'Ekranının çözünürlüğü.',
                'Bilgiler cihazından çıkmaz, hiçbir yere gönderilmez.',
              ],
            ),
            const SizedBox(height: Space.m),
            PrimaryButton(
              label: 'İzin ver ve algıla',
              icon: Icons.radar_rounded,
              onPressed: onDetect,
            ),
          ] else
            const BulletRow(
              'Bilgisayarının donanımını okumak için TrueRig\'in web '
              'sürümünü o bilgisayarda aç.',
              icon: Icons.computer_rounded,
            ),
        ],
      ),
    );
  }
}

class _ResultCard extends ConsumerWidget {
  const _ResultCard({
    required this.state,
    required this.onContinue,
    required this.onAgain,
  });

  final DetectionState state;
  final VoidCallback onContinue;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = state.result;
    final build = state.build;
    final palette = context.palette;
    final muted = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: palette.muted);
    final fromBrowser = r.report.source == 'browser';
    final integrated = r.unmatched
        .where(HardwareMatcher.isIntegratedGpu)
        .firstOrNull;
    final otherUnmatched = r.unmatched
        .where((n) => !HardwareMatcher.isIntegratedGpu(n))
        .toList();

    return SectionCard(
      title: 'Algılanan sistem',
      icon: Icons.memory_rounded,
      trailing: StatusPill(
        text: fromBrowser ? 'Tarayıcı' : 'Tam algılama',
        color: fromBrowser ? palette.warn : palette.good,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in [
            PartCategory.gpu,
            PartCategory.cpu,
            PartCategory.motherboard,
            PartCategory.ram,
          ])
            if (build.partFor(c) case final part?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PartThumb(fallbackIcon: c.icon),
                title: Text(part.displayName),
                subtitle: Text(c.label),
                trailing: Icon(Icons.check_circle_rounded, color: palette.good),
              ),
          if (r.build.cpu == null) _CpuChooser(state: state),
          if (state.suggestedResolution case final res?)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                'Ekran: ${r.report.screenWidth}×${r.report.screenHeight} → '
                'analiz ${res.label} ile yapılacak.',
                style: muted,
              ),
            ),
          if (build.gpu == null && integrated != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                'Tarayıcı tümleşik ekran kartını gösteriyor '
                '(${HardwareMatcher.displayName(integrated)}). Dizüstülerde '
                'tarayıcı genelde enerji tasarrufu için bunu kullanır. Harici '
                'ekran kartın varsa tam algılamayı kullan ya da kartını seç.',
                style: muted?.copyWith(color: palette.warn),
              ),
            ),
          if (r.ramNote case final note?)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(note, style: muted),
            ),
          if (otherUnmatched.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                '${otherUnmatched.map(HardwareMatcher.displayName).join(', ')} '
                'henüz listede yok. $kNotListedAdvice',
                style: muted,
              ),
            ),
          if (fromBrowser)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                'RAM ve anakart tarayıcıdan okunamaz. Windows aracını kullan '
                'ya da Cihazlarım\'dan ekle.',
                style: muted,
              ),
            ),
          const SizedBox(height: Space.l),
          PrimaryButton(
            onPressed: build.cpu == null ? null : onContinue,
            icon: Icons.speed_rounded,
            label: build.cpu != null && build.gpu == null
                ? 'Devam et, ekran kartını seç'
                : 'Bu sistemle analiz et',
          ),
          if (build.cpu == null)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                'Önce işlemcini seç.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: Space.s),
          TertiaryButton(
            onPressed: onAgain,
            icon: Icons.radar_rounded,
            label: fromBrowser
                ? 'Windows aracıyla tam algıla'
                : 'Yeniden algıla',
          ),
          TertiaryButton(
            onPressed: () => context.go('/devices?kind=pc'),
            label: 'Başka bir sistem seç',
          ),
        ],
      ),
    );
  }
}

/// Asks for the processor when it could not be read: a few chips, or the
/// searchable list when there are many possibilities.
class _CpuChooser extends ConsumerWidget {
  const _CpuChooser({required this.state});

  final DetectionState state;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final ctl = ref.read(detectionProvider.notifier);
    final part = await context.push<Part>(
      '/pick/part/cpu?mode=return&for=none',
    );
    if (part is Cpu) ctl.chooseCpu(part);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidates = state.result.cpuCandidates;
    final asChips = candidates.isNotEmpty && candidates.length <= _maxCpuChips;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.s),
        const Text('İşlemcinin adını okuyamadık. Listeden sen seç.'),
        const SizedBox(height: Space.s),
        const Explain(
          question: 'İşlemcimi nasıl bulurum?',
          answer:
              'Windows\'ta Ayarlar > Sistem > Hakkında sayfasını aç. '
              '"İşlemci" satırında adı yazar.',
        ),
        const SizedBox(height: Space.s),
        if (asChips)
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final cpu in candidates)
                ChoiceChip(
                  label: Text(cpu.model),
                  selected: state.chosenCpu?.id == cpu.id,
                  onSelected: (_) =>
                      ref.read(detectionProvider.notifier).chooseCpu(cpu),
                ),
            ],
          )
        else
          SecondaryButton(
            expand: true,
            icon: Icons.search_rounded,
            label: state.chosenCpu == null
                ? 'İşlemcimi listeden seç'
                : 'İşlemciyi değiştir',
            onPressed: () => _pick(context, ref),
          ),
      ],
    );
  }
}

class _HelperCard extends StatelessWidget {
  const _HelperCard({required this.controller, required this.onApply});

  final TextEditingController controller;
  final VoidCallback onApply;

  Future<void> _copyCommand(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: kHelperCommand));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Komut kopyalandı.')));
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Tam algılama (Windows)',
      icon: Icons.terminal_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BulletRow('1. Aracı indir.', icon: Icons.download_rounded),
          SecondaryButton(
            expand: true,
            icon: Icons.download_rounded,
            label: 'Aracı indir (detect.ps1)',
            onPressed: () => launchUrl(
              Uri.base.resolve(kHelperScriptPath),
              mode: LaunchMode.externalApplication,
            ),
          ),
          const SizedBox(height: Space.m),
          const BulletRow(
            '2. Komutu kopyala. Windows tuşu + R\'ye bas, komutu yapıştır, '
            'Enter\'a bas.',
            icon: Icons.keyboard_rounded,
          ),
          SecondaryButton(
            expand: true,
            icon: Icons.copy_rounded,
            label: 'Komutu kopyala',
            onPressed: () => _copyCommand(context),
          ),
          const SizedBox(height: Space.xs),
          const Footnote(
            'Bu izin yalnızca bu çalıştırma içindir; bilgisayarının ayarını '
            'değiştirmez. Başka bir site senden böyle bir komut çalıştırmanı '
            'isterse yapma. Emin değilsen parçalarını elle seç; sonuç aynı '
            'olur.',
          ),
          const SizedBox(height: Space.m),
          const BulletRow(
            '3. Araç kodu panoya koyar. Kodu buradaki kutuya yapıştır.',
            icon: Icons.content_paste_rounded,
          ),
          TextField(
            controller: controller,
            maxLength: HardwareReport.maxEncodedLength,
            decoration: const InputDecoration(
              counterText: '',
              hintText: 'Araçtan gelen kodu yapıştır',
              prefixIcon: Icon(Icons.key_rounded),
            ),
          ),
          const SizedBox(height: Space.m),
          PrimaryButton(label: 'Kodu uygula', onPressed: onApply),
          const SizedBox(height: Space.m),
          const ExplainNote(
            question: 'Bu araç güvenli mi?',
            answer:
                'Araç yalnızca işlemci, ekran kartı, RAM ve anakart bilgisini '
                'okur ve kodu panoya koyar. Hiçbir yere bir şey göndermez, '
                'site açmaz.',
          ),
        ],
      ),
    );
  }
}
