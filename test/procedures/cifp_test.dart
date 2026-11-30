import 'package:flightsim_companion/core/cifp.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cifp_fixture.dart';

void main() {
  final edfz = AirportProcedures.parse(edfzCifp);
  final edfe = AirportProcedures.parse(edfeCifp);
  String fixes(List<ProcedureLeg> legs) =>
      legs.map((l) => l.fix.isEmpty ? l.pathTerminator : l.fix).join(' ');

  test('procedures and runways', () {
    expect(edfz.stars.map((p) => p.ident), ['TESTA1Z', 'TESTB1Z']);
    expect(edfz.approaches.single.ident, 'I26Z');
    expect(edfe.sids.map((p) => p.ident), ['TESTD1E', 'TESTE1E']);
    final d = edfe.find(ProcedureKind.sid, 'TESTD1E')!;
    expect(d.servesRunway('26'), isTrue);
    expect(d.servesRunway('08'), isFalse);
    expect(d.servesRunway(null), isTrue);
    // A STAR without runway transitions serves every runway.
    expect(
      edfz.find(ProcedureKind.star, 'TESTA1Z')!.servesRunway('08'),
      isTrue,
    );
    expect(
      edfz.find(ProcedureKind.star, 'TESTB1Z')!.servesRunway('26'),
      isFalse,
    );
    expect(edfz.approaches.single.servesRunway('26'), isTrue);
    expect(edfz.approaches.single.servesRunway('08'), isFalse);
  });

  test('SID legs: runway transition, then the common route', () {
    final legs = edfe.find(ProcedureKind.sid, 'TESTD1E')!.legs(runway: '26');
    expect(fixes(legs), 'RW26 VA EF100 FFM');
    expect(legs[1].altitudeText, '≥1000');
    expect(legs[1].courseDeg, 264);
    expect(legs[2].turn, 'R');
    expect(legs[2].speedText, '≤180 kt');
  });

  test('STAR with transition and constraints as published', () {
    final p = edfz.find(ProcedureKind.star, 'TESTA1Z')!;
    expect(p.transitions, ['NORDO']);
    expect(fixes(p.legs(transition: 'NORDO')), 'NORDO TESTA ZF500');
    final testa = p.legs()[0];
    expect(testa.altitudeText, '6000–FL090');
    expect(testa.planningAltitudeFt, 6000);
    expect(testa.speedText, '≤250 kt');
    expect(p.legs(transition: 'NORDO').first.altitudeText, '≤FL100');
  });

  test('approach: transition, final and missed approach', () {
    final p = edfz.approaches.single;
    expect(p.transitions, ['ZF500']);
    final legs = p.legs(transition: 'ZF500');
    expect(fixes(legs), 'ZF500 ZF510 ZF520 RW26 CA TESTA TESTA');
    expect(legs[0].role, 'IAF');
    expect(legs[1].role, 'IF');
    expect(legs[2].role, 'FAF');
    expect(legs[2].altitudeText, '3000');
    expect(legs[3].role, 'MAP');
    expect(legs[3].missedApproach, isFalse);
    expect(legs.skip(4).every((l) => l.missedApproach), isTrue);
    expect(legs.last.isHold, isTrue);
    expect('${ApproachName.parse('I26Z')}', 'ILS Z 26');
    expect('${ApproachName.parse('R25CY')}', 'RNP Y 25C');
    expect('${ApproachName.parse('D08')}', 'VOR/DME 08');
  });

  test('selection round trip', () {
    const s = ProcedureSelection(sid: 'TESTD1E', star: 'TESTA1Z');
    final t = s.with_(ProcedureKind.approach, 'I26Z', 'ZF500');
    final back = ProcedureSelection.decode(t.encode())!;
    expect(back.sid, 'TESTD1E');
    expect(back.approach, 'I26Z');
    expect(back.approachTransition, 'ZF500');
    expect(back.idents, {'TESTD1E', 'TESTA1Z', 'I26Z'});
    expect(ProcedureSelection.decode('x'), isNull);
  });
}
