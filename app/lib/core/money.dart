/// Turkish lira formatting for the advisor's budget estimates.
library;

import 'package:intl/intl.dart';

/// USD → TRY rate used to turn catalog list prices into rough lira
/// estimates (there is no live price service).
/// Source: TCMB selling rate, 30.12.2026. Refresh both before a release.
const double kUsdTry = 51.7;
const String kUsdTryDate = '30.12.2026';

final NumberFormat _tl = NumberFormat.decimalPattern('tr');

/// "28.200 TL".
String formatTl(double value) => '${_tl.format(value.round())} TL';
