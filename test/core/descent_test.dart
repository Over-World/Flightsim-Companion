import 'package:flightsim_companion/core/descent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('targets', () {
    final vfr = DescentTarget.forFlight(
      ifr: false,
      destinationElevationFt: 400,
    );
    expect(vfr.altitudeFt, 1400);
    expect(vfr.beforeNm, 3);
    final ifr = DescentTarget.forFlight(
      ifr: true,
      destinationElevationFt: 1487,
    );
    expect(ifr.altitudeFt, 4487);
    expect(ifr.beforeNm, 10);
  });

  test('top of descent ahead', () {
    // FL260 to 3000 ft at 10 NM, 150 NM to go at 420 kt.
    final p = DescentPlan.compute(
      altitudeFt: 26000,
      target: const DescentTarget(3000, 10),
      remainingNm: 150,
      groundSpeedKt: 420,
    )!;
    expect(p.toLoseFt, 23000);
    expect(p.distanceNm, 140);
    // 3°: about 318 ft/NM → 72 NM.
    expect(p.descentDistanceNm, closeTo(72.3, 0.2));
    expect(p.distanceToTodNm, closeTo(67.7, 0.2));
    expect(p.timeToTod!.inMinutes, 9);
    expect(p.pathVerticalSpeed, closeTo(2229, 5));
    expect(p.state, DescentState.cruise);
  });

  test('past the top of descent and too high', () {
    DescentPlan at(double remaining) => DescentPlan.compute(
      altitudeFt: 5500,
      target: const DescentTarget(1400, 3),
      remainingNm: remaining,
      groundSpeedKt: 110,
    )!;
    // 4100 ft need 12.9 NM.
    expect(at(14).state, DescentState.descend);
    expect(at(14).timeToTod, isNull);
    expect(at(14).requiredVerticalSpeed, closeTo(4100 / (11 / 110 * 60), 1));
    expect(at(9).state, DescentState.high);
    expect(at(9).requiredAngle, greaterThan(4));
  });

  test('nothing to plan', () {
    expect(
      DescentPlan.compute(
        altitudeFt: 1450,
        target: const DescentTarget(1400, 3),
        remainingNm: 20,
        groundSpeedKt: 100,
      ),
      isNull,
    );
    expect(
      DescentPlan.compute(
        altitudeFt: 3000,
        target: const DescentTarget(1400, 3),
        remainingNm: 2,
        groundSpeedKt: 100,
      ),
      isNull,
    );
  });
}
