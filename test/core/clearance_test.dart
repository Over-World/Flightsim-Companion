import 'package:flightsim_companion/core/clearance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('readback in ICAO phraseology', () {
    const c = Clearance(
      limit: 'EDDM',
      route: 'ulki1g',
      altitude: '5000',
      frequency: '120.805',
      squawk: '4711',
    );
    expect(
      c.readback(callsign: 'DLH100'),
      'Cleared to EDDM, ULKI1G departure, climb 5000 ft, '
      'departure 120.805, squawk 4711, DLH100',
    );
    expect(c.frequencyKhz, 120805);
    expect(
      const Clearance(
        limit: 'EDDM',
        route: 'as filed',
        altitude: 'fl 70',
      ).readback(),
      'Cleared to EDDM, as filed, climb FL70',
    );
    expect(const Clearance().readback(), '');
    expect(const Clearance().isEmpty, isTrue);
  });

  test('altitude and frequency formats', () {
    expect(const Clearance(altitude: 'FL070').altitudeText, 'FL70');
    expect(const Clearance(altitude: '4000ft').altitudeText, '4000 ft');
    expect(const Clearance(altitude: 'A050').altitudeText, 'A050');
    expect(const Clearance(frequency: '118,1').frequencyKhz, 118100);
    expect(const Clearance(frequency: '137.5').frequencyKhz, isNull);
    expect(const Clearance(frequency: 'abc').frequencyKhz, isNull);
  });

  test('round trip', () {
    const c = Clearance(limit: 'EDDM', squawk: '1000');
    final back = Clearance.decode(c.encode())!;
    expect(back.limit, 'EDDM');
    expect(back.squawk, '1000');
    expect(back.route, '');
    expect(Clearance.decode(null), isNull);
    expect(Clearance.decode('[1]'), isNull);
    expect(Clearance.decode('{'), isNull);
  });
}
