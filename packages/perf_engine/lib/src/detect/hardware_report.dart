import 'dart:convert';

import 'package:perf_engine/src/data/part_catalog.dart';
import 'package:perf_engine/src/detect/hardware_matcher.dart';
import 'package:perf_engine/src/detect/spec_text_parser.dart';
import 'package:perf_engine/src/models/parts.dart';
import 'package:perf_engine/src/models/pc_build.dart';

/// One installed memory module as reported by the OS.
class RamModule {
  const RamModule({required this.sizeGb, required this.speedMts, this.type});

  final int sizeGb;
  final int speedMts;
  final MemoryType? type;
}

/// Hardware facts from the Windows helper script or the browser probe.
/// Every field is optional: the browser only knows the GPU and thread count.
class HardwareReport {
  const HardwareReport({
    this.cpuName,
    this.cores,
    this.threads,
    this.gpuNames = const [],
    this.ramModules = const [],
    this.boardName,
    this.screenWidth,
    this.screenHeight,
    this.source = 'unknown',
  });

  final String? cpuName;
  final int? cores;
  final int? threads;
  final List<String> gpuNames;
  final List<RamModule> ramModules;
  final String? boardName;
  final int? screenWidth;
  final int? screenHeight;

  /// 'browser' or 'windows-helper'.
  final String source;

  /// Max accepted size of the encoded helper payload.
  static const int maxEncodedLength = 4096;

  /// Decodes the base64url JSON payload produced by detect-windows.ps1.
  /// Returns null for anything malformed; never throws on user input.
  static HardwareReport? decode(String encoded) {
    if (encoded.isEmpty || encoded.length > maxEncodedLength) return null;
    try {
      final normalized = base64Url.normalize(encoded.trim());
      final json = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (json is! Map<String, dynamic> || json['v'] != 1) return null;
      final report = HardwareReport(
        cpuName: _str(json['cpu']),
        cores: _int(json['cores']),
        threads: _int(json['threads']),
        gpuNames: [
          for (final g in (json['gpus'] as List?) ?? const [])
            if (_str(g) != null) _str(g)!,
        ],
        ramModules: [
          for (final m in (json['ram'] as List?) ?? const [])
            if (m is Map<String, dynamic> && _int(m['gb']) != null)
              RamModule(
                sizeGb: _int(m['gb'])!,
                speedMts: _int(m['mts']) ?? 0,
                type: _smbiosMemoryType(_int(m['type'])),
              ),
        ],
        boardName: _str(json['board']),
        source: 'windows-helper',
      );
      // A code that names no part at all says nothing.
      final isEmpty = report.cpuName == null &&
          report.gpuNames.isEmpty &&
          report.ramModules.isEmpty &&
          report.boardName == null;
      return isEmpty ? null : report;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  int get totalRamGb => ramModules.fold(0, (a, m) => a + m.sizeGb);

  static String? _str(Object? v) {
    if (v is! String) return null;
    final s = v.trim();
    return s.isEmpty || s.length > 200 ? null : s;
  }

  /// Whole, finite, small and non-negative numbers only; null otherwise.
  static int? _int(Object? v) =>
      v is num && v >= 0 && v < 1 << 20 ? v.round() : null;

  /// SMBIOS type 17 memory type codes.
  static MemoryType? _smbiosMemoryType(int? code) => switch (code) {
        24 => MemoryType.ddr3,
        26 => MemoryType.ddr4,
        34 => MemoryType.ddr5,
        _ => null,
      };
}

/// What could be resolved against the catalog.
class DetectionResult {
  const DetectionResult({
    required this.report,
    required this.build,
    required this.cpuCandidates,
    required this.unmatched,
    this.ramNote,
  });

  final HardwareReport report;

  /// Parts that were identified; may be partial.
  final PcBuild build;

  /// When the CPU model is unknown (browser), plausible CPUs by thread count.
  final List<Cpu> cpuCandidates;

  /// Raw names that were detected but are not in the catalog yet.
  final List<String> unmatched;

  /// Set when the listed kit holds a different amount than the computer.
  final String? ramNote;
}

/// More than this is a broken code, not a home computer.
const int _maxHomeRamGb = 512;

class HardwareDetector {
  const HardwareDetector(this.matcher);

  final HardwareMatcher matcher;

  DetectionResult resolve(HardwareReport r) {
    var build = const PcBuild();
    final unmatched = <String>[];

    final cpuName = r.cpuName;
    final cpu = cpuName == null ? null : matcher.matchCpu(cpuName);
    if (cpu != null) {
      build = build.withPart(cpu);
    } else if (cpuName != null) {
      unmatched.add(cpuName);
    }

    // Prefer a discrete GPU when the system also reports an iGPU.
    for (final name in r.gpuNames) {
      final gpu = matcher.matchGpu(name);
      if (gpu != null) {
        build = build.withPart(gpu);
        break;
      }
    }
    if (build.gpu == null) unmatched.addAll(r.gpuNames);

    final boardName = r.boardName;
    final board =
        boardName == null ? null : matcher.matchMotherboard(boardName);
    if (board != null) build = build.withPart(board);

    String? ramNote;
    final mods = r.ramModules.where((m) => m.sizeGb > 0).toList();
    if (mods.isNotEmpty) {
      final type = _ramType(mods, cpu);
      final ram = _ramFrom(mods, type, cpu);
      final total = mods.fold<int>(0, (a, m) => a + m.sizeGb);
      if (ram != null) {
        build = build.withPart(ram);
        if (ram.totalGb != total) {
          ramNote = '$total GB RAM algılandı; hesap listedeki en yakın miktar '
              'olan ${ram.totalGb} GB ile yapılır.';
        }
      } else {
        unmatched.add('$total GB ${type.name.toUpperCase()} RAM');
      }
    }

    return DetectionResult(
      report: r,
      build: build,
      cpuCandidates: cpu == null && r.threads != null
          ? matcher.cpuCandidatesForThreads(r.threads!)
          : const [],
      unmatched: List.unmodifiable(unmatched),
      ramNote: ramNote,
    );
  }

  static MemoryType _ramType(List<RamModule> mods, Cpu? cpu) =>
      mods.first.type ??
      (cpu != null && cpu.memoryTypes.length == 1
          ? cpu.memoryTypes.first
          : MemoryType.ddr5);

  /// The catalog kit closest to the installed modules, so a saved system can
  /// be restored by id. Null when no kit of that kind has a similar capacity.
  Ram? _ramFrom(List<RamModule> mods, MemoryType type, Cpu? cpu) {
    final catalog = matcher.catalog;
    // A soldered (laptop) processor means laptop memory.
    final formFactor = cpu != null && isSolderedCpu(cpu)
        ? RamFormFactor.sodimm
        : RamFormFactor.dimm;
    final total = mods.fold<int>(0, (a, m) => a + m.sizeGb);
    final capacity = _closestCapacity(catalog, type, formFactor, total);
    if (capacity == null) return null;
    final speed = mods.map((m) => m.speedMts).reduce((a, b) => a < b ? a : b);
    return nearestGenericRam(
      catalog,
      type,
      capacity,
      speed > 0 ? speed : null,
      formFactor: formFactor,
      moduleCount: mods.length,
    );
  }

  /// Nearest kit size within a factor of 1.5; a tie takes the smaller one so
  /// the computer is never described as better than it is. More memory than
  /// the largest kit counts as that kit.
  static int? _closestCapacity(
    PartCatalog catalog,
    MemoryType type,
    RamFormFactor formFactor,
    int total,
  ) {
    int? best;
    for (final r in catalog.rams) {
      if (r.type != type || r.formFactor != formFactor) continue;
      final gap = (r.totalGb - total).abs();
      final bestGap = best == null ? null : (best - total).abs();
      if (bestGap == null ||
          gap < bestGap ||
          (gap == bestGap && r.totalGb < best!)) {
        best = r.totalGb;
      }
    }
    if (best == null || best * 2 > total * 3) return null;
    final isLargest = !catalog.rams.any(
      (r) => r.type == type && r.formFactor == formFactor && r.totalGb > best!,
    );
    final isTooFar = total * 2 > best * 3;
    return isTooFar && !(isLargest && total <= _maxHomeRamGb) ? null : best;
  }
}
