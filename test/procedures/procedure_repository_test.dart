import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flightsim_companion/core/cifp.dart';
import 'package:flightsim_companion/data/db/database.dart';
import 'package:flightsim_companion/data/procedures/procedure_repository.dart';
import 'package:flightsim_companion/data/repositories/aircraft_repository.dart';
import 'package:flightsim_companion/data/repositories/flight_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fixtures.dart';
import 'cifp_fixture.dart';

void main() {
  late AppDatabase db;
  var online = true;
  final requests = <Uri>[];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    online = true;
    requests.clear();
  });
  tearDown(() => db.close());

  ProcedureRepository repo() => ProcedureRepository(
    db,
    client: MockClient((r) async {
      requests.add(r.url);
      if (!online) throw http.ClientException('offline');
      final icao = r.url.pathSegments.last;
      if (r.headers['Authorization'] != 'Bearer t') {
        return http.Response('{"error":"unauthorized"}', 401);
      }
      if (icao == 'EDNO') return http.Response('{"error":"noData"}', 503);
      return icao == 'EDFE' || icao == 'EDFZ'
          ? http.Response(procedureBody(icao), 200)
          : http.Response('{"error":"not found"}', 404);
    }),
  );

  test('loads, caches and works offline', () async {
    final r = repo();
    final d = await r.load('edfz', host: '192.168.1.2', port: 8088, token: 't');
    expect(
      requests.single.toString(),
      'http://192.168.1.2:8088/v1/procedures/EDFZ',
    );
    expect(d.airac, '2611');
    expect(d.procedures.stars, hasLength(2));
    expect(d.positions['RW26'], (49.9667, 8.15));

    // From the cache without asking again.
    await r.load('EDFZ', host: '192.168.1.2', port: 8088, token: 't');
    expect(requests, hasLength(1));

    // Refresh while offline falls back to the cache.
    online = false;
    final cached = await r.load(
      'EDFZ',
      host: '192.168.1.2',
      port: 8088,
      token: 't',
      refresh: true,
    );
    expect(cached.procedures.approaches.single.ident, 'I26Z');

    await expectLater(
      r.load('EDFE', host: '192.168.1.2', port: 8088, token: 't'),
      throwsA(
        isA<ProcedureException>().having(
          (e) => e.error,
          'error',
          ProcedureError.unreachable,
        ),
      ),
    );
    online = true;
    await expectLater(
      r.load('EDXX', host: '192.168.1.2', port: 8088, token: 't'),
      throwsA(
        isA<ProcedureException>().having(
          (e) => e.error,
          'error',
          ProcedureError.notFound,
        ),
      ),
    );
    for (final (icao, token, error) in [
      ('EDFE', 'stale', ProcedureError.unauthorized),
      ('EDNO', 't', ProcedureError.noData),
    ]) {
      await expectLater(
        r.load(icao, host: '192.168.1.2', port: 8088, token: token),
        throwsA(
          isA<ProcedureException>().having((e) => e.error, 'error', error),
        ),
      );
    }
    await expectLater(
      r.load('EDFE', host: '', port: 8088, token: 't'),
      throwsA(
        isA<ProcedureException>().having(
          (e) => e.error,
          'error',
          ProcedureError.noHost,
        ),
      ),
    );
  });

  test('procedure waypoints and inserting them into the route', () async {
    await AircraftRepository(db).seedDefaults();
    await insertNavdataFixtures(db);
    final flights = FlightRepository(db);
    final id = await createFixtureFlight(flights);
    final r = repo();
    final dep = await r.load('EDFE', host: 'pc', port: 8088, token: 't');
    final dest = await r.load('EDFZ', host: 'pc', port: 8088, token: 't');

    final sid = procedureWaypoints(
      dep,
      dep.procedures.find(ProcedureKind.sid, 'TESTD1E')!,
      runway: '26',
      tasKt: 110,
    );
    // RW26 and the VA leg have no route point.
    expect(sid.map((w) => w.ident.value), ['EF100', 'FFM']);
    expect(sid.first.tasKt.value, 110);
    expect(sid.first.notes.value, '≤180 kt');
    expect(sid.last.altitudeFt.value, 3000);
    expect(sid.last.via.value, 'TESTD1E');

    final app = procedureWaypoints(
      dest,
      dest.procedures.approaches.single,
      transition: 'ZF500',
    );
    // Missed approach and runway are left out.
    expect(app.map((w) => w.ident.value), ['ZF500', 'ZF510', 'ZF520']);
    expect(app.last.notes.value, '3000 · FAF');
    expect(app[1].tasKt.value, 220);

    final star = procedureWaypoints(
      dest,
      dest.procedures.find(ProcedureKind.star, 'TESTA1Z')!,
      transition: 'NORDO',
    );
    await flights.applyProcedures(
      id,
      departure: sid,
      arrival: [...star, ...app],
      replace: {'TESTD1E', 'TESTA1Z', 'I26Z'},
    );
    Future<List<String>> route() async => [
      for (final w in (await flights.loadFlight(id))!.waypoints) w.ident,
    ];
    // FFM was already in the route and isn't doubled; STAR and approach
    // join at ZF500.
    expect(await route(), [
      'EDFE',
      'EF100',
      'FFM',
      'NORDO',
      'TESTA',
      'ZF500',
      'ZF510',
      'ZF520',
      'EDFZ',
    ]);

    // Choosing again replaces the procedure waypoints only.
    await flights.applyProcedures(
      id,
      departure: const [],
      arrival: app,
      replace: {'TESTD1E', 'TESTA1Z', 'I26Z'},
    );
    expect(await route(), ['EDFE', 'FFM', 'ZF500', 'ZF510', 'ZF520', 'EDFZ']);
    final w = (await flights.loadFlight(id))!.waypoints;
    expect([for (final x in w) x.sequence], [0, 1, 2, 3, 4, 5]);
    expect(w[1].via, isNull);

    await flights.updateFlight(
      id,
      FlightsCompanion(
        procedures: Value(const ProcedureSelection(approach: 'I26Z').encode()),
      ),
    );
    expect(
      ProcedureSelection.decode(
        (await flights.loadFlight(id))!.flight.procedures,
      )!.approach,
      'I26Z',
    );
  });
}
