import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:darbogaz/app.dart';
import 'package:darbogaz/core/devices.dart';

/// The bundled fonts' OFL texts, listed with the package licences.
Stream<LicenseEntry> fontLicenses() async* {
  for (final (name, file) in const [
    ('Inter', 'assets/fonts/Inter-OFL.txt'),
    ('JetBrains Mono', 'assets/fonts/JetBrainsMono-OFL.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString(file));
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(fontLicenses);
  // Saved PC build / phone / watch are restored before the first frame.
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const DarbogazApp(),
    ),
  );
}
