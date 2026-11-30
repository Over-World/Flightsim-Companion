import 'package:flightsim_companion/core/holding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HoldingEntry entry(double inbound, double toFix, {bool right = true}) =>
      HoldingSolution.entrySector(
        inboundCourse: inbound,
        rightTurns: right,
        courseToFix: toFix,
      );

  group('entry sectors, inbound 360', () {
    test('right-hand pattern', () {
      // Along the inbound course and from the holding side: direct.
      expect(entry(360, 360), HoldingEntry.direct);
      expect(entry(360, 90), HoldingEntry.direct); // from the west
      expect(entry(360, 300), HoldingEntry.direct);
      // From the north-east, the non-holding side ahead: parallel.
      expect(entry(360, 215), HoldingEntry.parallel);
      expect(entry(360, 270), HoldingEntry.parallel); // from the east
      expect(entry(360, 181), HoldingEntry.parallel);
      // From the north-west: teardrop.
      expect(entry(360, 145), HoldingEntry.teardrop);
      expect(entry(360, 179), HoldingEntry.teardrop);
      expect(entry(360, 112), HoldingEntry.teardrop);
      expect(entry(360, 105), HoldingEntry.direct);
    });

    test('left-hand pattern is mirrored', () {
      expect(entry(360, 360, right: false), HoldingEntry.direct);
      expect(entry(360, 145, right: false), HoldingEntry.parallel);
      expect(entry(360, 215, right: false), HoldingEntry.teardrop);
      expect(entry(360, 270, right: false), HoldingEntry.direct);
    });

    test('rotates with the inbound course', () {
      expect(entry(90, 90 + 215), HoldingEntry.parallel);
      expect(entry(270, (270 + 145) % 360), HoldingEntry.teardrop);
    });
  });

  test('entry headings', () {
    final teardrop = HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: true,
      courseToFix: 145,
      trueAirspeed: 120,
    )!;
    expect(teardrop.entry, HoldingEntry.teardrop);
    expect(teardrop.entryHeading, 150);
    final left = HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: false,
      courseToFix: 215,
      trueAirspeed: 120,
    )!;
    expect(left.entryHeading, 210);
    final parallel = HoldingSolution.compute(
      inboundCourse: 90,
      rightTurns: true,
      courseToFix: 305,
      trueAirspeed: 120,
    )!;
    expect(parallel.entryHeading, 270);
    expect(
      HoldingSolution.compute(
        inboundCourse: 90,
        rightTurns: true,
        courseToFix: 90,
        trueAirspeed: 120,
      )!.entryHeading,
      isNull,
    );
  });

  test('no wind: one-minute legs, headings equal courses', () {
    final h = HoldingSolution.compute(
      inboundCourse: 270,
      rightTurns: true,
      courseToFix: 270,
      trueAirspeed: 120,
      altitudeFt: 5000,
    )!;
    expect(h.inboundHeading, closeTo(270, 1e-9));
    expect(h.outboundHeading, closeTo(90, 1e-9));
    expect(h.legTime, const Duration(minutes: 1));
    expect(h.outboundTime, const Duration(minutes: 1));
    expect(h.maxIas, 230);
    expect(h.nearSectorBoundary, isFalse);
  });

  test('wind: triple drift outbound and adjusted timing', () {
    // Crosswind from the east on inbound 360.
    final x = HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: true,
      courseToFix: 360,
      trueAirspeed: 120,
      windFrom: 90,
      windSpeed: 20,
    )!;
    // WCA ≈ +9.6°: inbound 010, outbound 180 − 29 = 151.
    expect(x.inboundHeading, closeTo(9.6, 0.1));
    expect(x.outboundHeading, closeTo(151.2, 0.3));
    expect(x.outboundTime!.inSeconds, 60);

    // 20 kt headwind on the inbound leg: outbound is shorter.
    final head = HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: true,
      courseToFix: 360,
      trueAirspeed: 120,
      windFrom: 360,
      windSpeed: 20,
    )!;
    // (100 * 60 - 20 * 60) / 140 = 34 s.
    expect(head.outboundTime!.inSeconds, 34);
    // Tailwind inbound: outbound is longer. (140 * 60 + 20 * 60) / 100.
    final tail = HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: true,
      courseToFix: 360,
      trueAirspeed: 120,
      windFrom: 180,
      windSpeed: 20,
    )!;
    expect(tail.outboundTime!.inSeconds, 96);
  });

  test('altitude: leg time and speed limits', () {
    HoldingSolution at(double ft) => HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: true,
      courseToFix: 360,
      trueAirspeed: 400,
      altitudeFt: ft,
    )!;
    expect(at(15000).legTime, const Duration(seconds: 90));
    expect(at(15000).maxIas, 240);
    expect(at(30000).maxIas, 265);
    expect(at(37000).maxIas, isNull);
    // Bank limited to 25° at 400 kt: slower turns, but still symmetric.
    expect(at(30000).outboundTime, const Duration(seconds: 90));
  });

  test('near a sector boundary', () {
    final h = HoldingSolution.compute(
      inboundCourse: 360,
      rightTurns: true,
      courseToFix: 108,
      trueAirspeed: 120,
    )!;
    expect(h.nearSectorBoundary, isTrue);
  });
}
