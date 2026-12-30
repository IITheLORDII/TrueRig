import 'package:darbogaz/core/devices.dart';
import 'package:darbogaz/core/grades.dart';

/// The result as plain text to paste into a message. [model] is the hardware
/// name, never the name the user gave the device.
String resultText({
  required DeviceKind kind,
  required String model,
  required Grade overall,
  required List<({String subject, Grade grade})> grades,
}) {
  final mine = switch (kind) {
    DeviceKind.pc => 'bilgisayarım',
    DeviceKind.phone => 'telefonum',
    DeviceKind.watch => 'saatim',
  };
  return [
    "TrueRig'e göre $mine: ${overall.word}",
    model,
    for (final g in grades) '${g.subject}: ${g.grade.word}',
    'Bunlar tahmindir, ölçüm değil.',
  ].join('\n');
}
