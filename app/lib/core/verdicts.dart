/// One place for every "is this good?" threshold so every screen uses the
/// same words and colours.
library;

import 'package:darbogaz/core/widgets/common.dart';

/// 60+ smooth, 30–60 playable, below 30 stutters.
const double kFpsSmooth = 60;
const double kFpsPlayable = 30;

/// Local AI: from 10 tokens/s on, answers are comfortable to read.
const double kTpsUsable = 10;

Tone fpsTone(double fps) => fps >= kFpsSmooth
    ? Tone.good
    : fps >= kFpsPlayable
    ? Tone.warn
    : Tone.bad;

String fpsWord(double fps) => fps >= kFpsSmooth
    ? 'akıcı'
    : fps >= kFpsPlayable
    ? 'oynanır'
    : 'takılır';
