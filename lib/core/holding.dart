import 'dart:math' as math;

import 'e6b.dart';
import 'nav_math.dart';

enum HoldingEntry { direct, parallel, teardrop }

/// Holding entry and wind-corrected pattern (ICAO PANS-OPS).
///
/// All directions in one reference (usually magnetic, as published and as
/// the ATIS gives the wind). Right-hand patterns are standard.
class HoldingSolution {
  const HoldingSolution({
    required this.entry,
    required this.nearSectorBoundary,
    required this.inboundCourse,
    required this.rightTurns,
    required this.entryHeading,
    required this.inboundHeading,
    required this.outboundHeading,
    required this.legTime,
    required this.outboundTime,
    required this.maxIas,
  });

  /// [courseToFix]: the aircraft's track to the holding fix. [legTime] is the
  /// inbound leg time; `null` = 1 min up to FL140, 1.5 min above.
  /// Returns `null` without TAS or when the wind is too strong.
  static HoldingSolution? compute({
    required double inboundCourse,
    required bool rightTurns,
    required double courseToFix,
    required double trueAirspeed,
    double windFrom = 0,
    double windSpeed = 0,
    double altitudeFt = 0,
    Duration? legTime,
  }) {
    if (trueAirspeed <= 0) return null;
    final c = normalizeDegrees(inboundCourse);
    final outbound = normalizeDegrees(c + 180);
    final s = rightTurns ? 1.0 : -1.0;
    final entry = entrySector(
      inboundCourse: c,
      rightTurns: rightTurns,
      courseToFix: courseToFix,
    );

    final inbound = solveWind(
      trueCourse: c,
      trueAirspeed: trueAirspeed,
      windFrom: windFrom,
      windSpeed: windSpeed,
    );
    if (inbound == null) return null;
    final wca = inbound.windCorrectionAngle;

    // Rule of thumb: outbound, three times the inbound drift correction
    // into the wind, so the turns' drift is compensated too.
    final outboundHeading = normalizeDegrees(outbound - 3 * wca);

    // Tailwind component on the inbound leg (negative = headwind).
    final tail = -windSpeed * math.cos((windFrom - c) * math.pi / 180);
    final leg = legTime ?? Duration(seconds: altitudeFt > 14000 ? 90 : 60);

    // Rate one turn, at most 25° bank: the time for 180°.
    final bank = math.min(bankForTurnRate(trueAirspeed), 25.0);
    final halfTurn = fullTurnTime(trueAirspeed, bank).inMilliseconds / 2000;

    // Timing starts abeam the fix. The inbound turn drifts the aircraft by
    // the along-track wind; the outbound time makes up for it so that the
    // inbound leg takes [leg]:
    // (TAS - w) * tOut - w * tTurn = (TAS + w) * tIn.
    final gsOut = trueAirspeed - tail;
    final gsIn = trueAirspeed + tail;
    final outSeconds = gsOut <= 0
        ? double.nan
        : (gsIn * leg.inSeconds + tail * halfTurn) / gsOut;

    final double? entryHeading = switch (entry) {
      HoldingEntry.direct => null,
      // Parallel to the inbound track on the non-holding side.
      HoldingEntry.parallel => outbound,
      // 30° from the outbound track towards the holding side.
      HoldingEntry.teardrop => normalizeDegrees(outbound - s * 30),
    };

    return HoldingSolution(
      entry: entry,
      nearSectorBoundary: _nearBoundary(c, rightTurns, courseToFix),
      inboundCourse: c,
      rightTurns: rightTurns,
      entryHeading: entryHeading,
      inboundHeading: inbound.trueHeading,
      outboundHeading: outboundHeading,
      legTime: leg,
      outboundTime: outSeconds.isFinite && outSeconds > 0
          ? Duration(seconds: outSeconds.round())
          : null,
      maxIas: maxHoldingIas(altitudeFt),
    );
  }

  /// Sector of the aircraft's position relative to the fix: 110° parallel,
  /// 70° teardrop, 180° direct, divided by the inbound track extended
  /// beyond the fix and the line at 70° to it.
  static HoldingEntry entrySector({
    required double inboundCourse,
    required bool rightTurns,
    required double courseToFix,
  }) {
    final r = _relativePosition(inboundCourse, rightTurns, courseToFix);
    if (r < 110) return HoldingEntry.parallel;
    if (r <= 290) return HoldingEntry.direct;
    return HoldingEntry.teardrop;
  }

  /// Bearing of the aircraft from the fix relative to the inbound course,
  /// mirrored for left-hand patterns, in [0, 360).
  static double _relativePosition(double c, bool right, double toFix) {
    final bearingFromFix = toFix + 180;
    final r = normalizeDegrees(bearingFromFix - c);
    return right ? r : normalizeDegrees(-r);
  }

  /// Within 5° of a sector boundary either entry is acceptable.
  static bool _nearBoundary(double c, bool right, double toFix) {
    final r = _relativePosition(c, right, toFix);
    return [0.0, 110.0, 290.0, 360.0].any((b) => (r - b).abs() <= 5);
  }

  /// ICAO maximum holding speed (normal conditions), `null` above FL340
  /// where it is Mach 0.83.
  static int? maxHoldingIas(double altitudeFt) {
    if (altitudeFt <= 14000) return 230;
    if (altitudeFt <= 20000) return 240;
    if (altitudeFt <= 34000) return 265;
    return null;
  }

  final HoldingEntry entry;
  final bool nearSectorBoundary;
  final double inboundCourse;
  final bool rightTurns;

  /// First heading after the fix for parallel and teardrop entries.
  final double? entryHeading;
  final double inboundHeading;
  final double outboundHeading;

  /// Inbound leg time.
  final Duration legTime;

  /// Outbound time from abeam the fix; `null` if the wind is too strong.
  final Duration? outboundTime;
  final int? maxIas;

  double get outboundCourse => normalizeDegrees(inboundCourse + 180);
}
