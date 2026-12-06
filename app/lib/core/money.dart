/// Turkish lira formatting for the advisor's budget estimates.
library;

import 'package:intl/intl.dart';

/// USD → TRY rate used to turn catalog list prices into rough lira
/// estimates (there is no live price service).
const double kUsdTry = 41;

final NumberFormat _tl = NumberFormat.decimalPattern('tr');

/// "28.200 TL".
String formatTl(double value) => '${_tl.format(value.round())} TL';
