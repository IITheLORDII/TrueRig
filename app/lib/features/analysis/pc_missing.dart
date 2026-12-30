import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perf_engine/perf_engine.dart';

import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/providers.dart';
import 'package:darbogaz/core/widgets/flow.dart';
import 'package:darbogaz/features/device/add_device_sheet.dart';

/// The part still needed when only one of processor and graphics card is
/// chosen; null when both or neither are.
PartCategory? missingCorePart(PcBuild build) =>
    switch ((build.cpu, build.gpu)) {
      (_?, null) => PartCategory.gpu,
      (null, _?) => PartCategory.cpu,
      _ => null,
    };

/// "Ekran kartını da seç" / "İşlemcini de seç".
String chooseAlso(PartCategory missing) =>
    missing == PartCategory.gpu ? 'Ekran kartını da seç' : 'İşlemcini de seç';

/// Shown instead of results until the PC has a processor and a graphics
/// card: asks for the one that is missing, or for a computer.
class PcMissing extends ConsumerWidget {
  const PcMissing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missing = missingCorePart(ref.watch(buildProvider));
    if (missing == null) {
      return StatView.empty(
        icon: Icons.computer_rounded,
        message:
            'Parça bilmen şart değil. Laptopunun ya da hazır bilgisayarının '
            'adını seç, ne kadar iyi olduğunu söyleyelim.',
        actionLabel: 'Bilgisayarımı ekle',
        onAction: () => showAddDeviceSheet(context, ref, DeviceKind.pc),
      );
    }
    return StatView.empty(
      icon: Icons.computer_rounded,
      message: missing == PartCategory.gpu
          ? 'Az kaldı. Bilgisayarının notu için ekran kartı da gerekli.'
          : 'Az kaldı. Bilgisayarının notu için işlemci de gerekli.',
      actionLabel: chooseAlso(missing),
      onAction: () => context.push('/pick/part/${missing.name}'),
    );
  }
}
