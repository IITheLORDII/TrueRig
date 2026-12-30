import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/saved_devices.dart';
import 'package:darbogaz/features/detect/browser_probe.dart';

/// Result of the last detection, with the CPU the user picked (if the probe
/// could not identify it).
@immutable
class DetectionState {
  const DetectionState({required this.result, this.chosenCpu});

  final DetectionResult result;
  final Cpu? chosenCpu;

  PcBuild get build {
    final cpu = chosenCpu;
    return cpu == null ? result.build : result.build.withPart(cpu);
  }

  /// Gaming resolution implied by the physical screen size.
  Resolution? get suggestedResolution {
    final w = result.report.screenWidth;
    if (w == null) return null;
    if (w >= 3800) return Resolution.p2160;
    if (w >= 2500) return Resolution.p1440;
    return Resolution.p1080;
  }

  DetectionState withCpu(Cpu cpu) =>
      DetectionState(result: result, chosenCpu: cpu);
}

final detectionProvider =
    NotifierProvider<DetectionController, DetectionState?>(
      DetectionController.new,
    );

class DetectionController extends Notifier<DetectionState?> {
  @override
  DetectionState? build() => null;

  HardwareDetector get _detector =>
      HardwareDetector(HardwareMatcher(ref.read(catalogProvider)));

  /// Reads the browser after the user consented. Returns false off-web.
  bool detectFromBrowser() {
    final report = probeBrowser();
    if (report == null) return false;
    state = DetectionState(result: _detector.resolve(report));
    return true;
  }

  /// Applies a code produced by the Windows helper. Returns false if invalid.
  bool detectFromCode(String code) {
    final report = HardwareReport.decode(code.trim());
    if (report == null) return false;
    state = DetectionState(result: _detector.resolve(report));
    return true;
  }

  void chooseCpu(Cpu cpu) {
    final s = state;
    if (s != null) state = s.withCpu(cpu);
  }

  /// Forgets the result, to detect again.
  void clear() => state = null;

  /// Saves the detected PC as a new device; the current one is kept. Fills
  /// an empty slot in place. A saved PC with the same processor and graphics
  /// card is that PC: it is opened and updated, keeping its name and the
  /// parts detection cannot see (case, power supply…).
  void applyToBuild() {
    final s = state;
    if (s == null) return;
    final known = _savedCopyOf(s.build);
    if (known != null) {
      ref.read(savedDevicesProvider.notifier).switchTo(DeviceKind.pc, known);
      final old = ref.read(buildProvider);
      final merged = s.build.parts.fold(old, (b, p) => b.withPart(p));
      List<String> ids(PcBuild b) => [for (final p in b.parts) p.id];
      if (!listEquals(ids(old), ids(merged))) {
        ref.read(buildProvider.notifier).replace(merged);
      }
    } else {
      if (ref.read(buildProvider).parts.isNotEmpty) {
        ref.read(savedDevicesProvider.notifier).addNew(DeviceKind.pc);
      }
      ref.read(prebuiltProvider.notifier).clear();
      ref.read(buildProvider.notifier).replace(s.build);
    }
    final res = s.suggestedResolution;
    if (res != null) {
      ref
          .read(analysisSettingsProvider.notifier)
          .update((a) => a.copyWith(resolution: res));
    }
  }

  /// Slot of the saved PC with this processor and graphics card, if any.
  /// Built-in graphics are often not recognised, so a missing card on either
  /// side still counts as the same PC.
  int? _savedCopyOf(PcBuild build) {
    if (build.cpu == null) return null;
    final catalog = ref.read(catalogProvider);
    final i = ref.read(savedDevicesProvider).of(DeviceKind.pc).indexWhere((d) {
      if (d.isEmpty) return false;
      final b = pcBuildOf(d, catalog);
      if (b.cpu?.id != build.cpu!.id) return false;
      return build.gpu == null || b.gpu == null || b.gpu!.id == build.gpu!.id;
    });
    return i < 0 ? null : i;
  }
}
