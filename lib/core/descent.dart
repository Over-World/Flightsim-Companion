import 'dart:math' as math;

import 'e6b.dart';

enum DescentState {
  /// Top of descent still ahead.
  cruise,

  /// At or past the top of descent, the path is still flyable.
  descend,

  /// More than 1° steeper than planned is needed.
  high,
}

/// Where the descent must end: [altitudeFt] reached [beforeNm] before the
/// destination.
class DescentTarget {
  const DescentTarget(this.altitudeFt, this.beforeNm);

  /// VFR: pattern altitude (elevation + 1000 ft) 3 NM before the field.
  /// IFR: 3000 ft above the field 10 NM out, about a 3° glide path.
  factory DescentTarget.forFlight({
    required bool ifr,
    required double destinationElevationFt,
  }) => ifr
      ? DescentTarget(destinationElevationFt + 3000, 10)
      : DescentTarget(destinationElevationFt + 1000, 3);

  final double altitudeFt;
  final double beforeNm;
}

/// Live descent planning on a constant path angle.
class DescentPlan {
  const DescentPlan({
    required this.toLoseFt,
    required this.distanceNm,
    required this.descentDistanceNm,
    required this.groundSpeedKt,
    required this.pathDegrees,
  });

  /// [remainingNm]: along the route to the destination. `null` when there is
  /// nothing to lose any more or the target point is already behind.
  static DescentPlan? compute({
    required double altitudeFt,
    required DescentTarget target,
    required double remainingNm,
    required double groundSpeedKt,
    double pathDegrees = 3,
  }) {
    final lose = altitudeFt - target.altitudeFt;
    final distance = remainingNm - target.beforeNm;
    if (lose <= 100 || distance <= 0 || pathDegrees <= 0) return null;
    return DescentPlan(
      toLoseFt: lose,
      distanceNm: distance,
      descentDistanceNm: descentDistance(lose, pathDegrees: pathDegrees),
      groundSpeedKt: groundSpeedKt,
      pathDegrees: pathDegrees,
    );
  }

  final double toLoseFt;

  /// To the point where the target altitude must be reached.
  final double distanceNm;

  /// Needed on the planned path.
  final double descentDistanceNm;
  final double groundSpeedKt;
  final double pathDegrees;

  /// Negative once past the top of descent.
  double get distanceToTodNm => distanceNm - descentDistanceNm;

  Duration? get timeToTod => groundSpeedKt < 20 || distanceToTodNm <= 0
      ? null
      : Duration(seconds: (distanceToTodNm / groundSpeedKt * 3600).round());

  /// Vertical speed for the planned path at the current ground speed.
  double get pathVerticalSpeed =>
      verticalSpeedForPath(groundSpeedKt, pathDegrees: pathDegrees);

  /// Vertical speed to reach the target from here.
  double get requiredVerticalSpeed => verticalSpeedForDistance(
    altitudeFt: toLoseFt,
    distanceNm: distanceNm,
    groundSpeed: groundSpeedKt,
  );

  /// Path angle needed from here.
  double get requiredAngle =>
      math.atan(toLoseFt / (distanceNm * feetPerNm)) * 180 / math.pi;

  DescentState get state {
    if (distanceToTodNm > 0) return DescentState.cruise;
    return requiredAngle > pathDegrees + 1
        ? DescentState.high
        : DescentState.descend;
  }
}
