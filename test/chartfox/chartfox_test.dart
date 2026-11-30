import 'package:drift/native.dart';
import 'package:flightsim_companion/core/service_credentials.dart';
import 'package:flightsim_companion/data/chartfox/chartfox_auth.dart';
import 'package:flightsim_companion/data/chartfox/chartfox_repository.dart';
import 'package:flightsim_companion/data/db/database.dart';
import 'package:flightsim_companion/data/repositories/charts_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:io';

import 'chartfox_fixture.dart';

void main() {
  late FakeChartFox fox;
  var online = true;
  late http.Client client;
  var now = DateTime(2026, 12, 1, 12);

  setUp(() {
    fox = FakeChartFox();
    online = true;
    now = DateTime(2026, 12, 1, 12);
    client = MockClient((r) async {
      if (!online) throw http.ClientException('offline');
      return fox.handle(r) ?? http.Response('', 404);
    });
  });

  ChartFoxAuth auth({ChartFoxTokenStore? store}) => ChartFoxAuth(
    config: StaticServiceCredentials(chartFox: chartFoxClient),
    store: store ?? MemoryChartFoxTokenStore(),
    client: client,
    authenticate: fox.login,
    clock: () => now,
  );

  group('RemoteServiceConfig', () {
    test('loads, stores and survives being offline', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var answer = 200;
      final c = MockClient((r) async {
        expect(r.url.toString(), 'https://fsc-api.example/v1/config');
        if (answer == 0) throw http.ClientException('offline');
        return http.Response(
          '{"version":1,"chartfox":{"clientId":"abc","apiUrl":"https://api.chartfox.org"},"openaip":{"available":false}}',
          answer,
        );
      });
      final config = RemoteServiceConfig(
        prefs,
        client: c,
        baseUri: Uri.parse('https://fsc-api.example'),
      );
      // Built in, before the service ever answered.
      expect(
        config.oauthClient(AppService.chartFox)!.clientId,
        builtInChartFoxClient.clientId,
      );
      var notified = 0;
      config.addListener(() => notified++);
      await config.refresh();
      expect(notified, 1);
      expect(config.oauthClient(AppService.chartFox)!.clientId, 'abc');
      expect(
        config.oauthClient(AppService.chartFox)!.tokenUrl.toString(),
        'https://api.chartfox.org/oauth/token',
      );
      expect(config.isAvailable(AppService.openAip), isFalse);

      // A new start without network uses the stored answer.
      answer = 0;
      final again = RemoteServiceConfig(
        prefs,
        client: c,
        baseUri: Uri.parse('https://fsc-api.example'),
      );
      await again.refresh();
      expect(again.oauthClient(AppService.chartFox)!.clientId, 'abc');

      // A service without a ChartFox client keeps the built-in one.
      final plain = RemoteServiceConfig(
        prefs,
        client: MockClient(
          (_) async => http.Response('{"version":1,"chartfox":null}', 200),
        ),
        baseUri: Uri.parse('https://fsc-api.example'),
      );
      await plain.refresh();
      expect(
        plain.oauthClient(AppService.chartFox)!.clientId,
        builtInChartFoxClient.clientId,
      );
    });
  });

  group('ChartFoxAuth', () {
    test('PKCE login, user name, refresh and logout', () async {
      final store = MemoryChartFoxTokenStore();
      final a = auth(store: store);
      await a.load();
      expect(a.isLoggedIn, isFalse);
      expect(await a.accessToken(), isNull);

      await a.login();
      expect(a.isLoggedIn, isTrue);
      expect(a.userName, 'Test Pilot');
      expect(await a.accessToken(), 'access-1');

      // Stored across restarts.
      final restarted = auth(store: store);
      await restarted.load();
      expect(restarted.userName, 'Test Pilot');

      // Expired: refreshed once, even with parallel calls.
      now = now.add(const Duration(hours: 2));
      final tokens = await Future.wait([a.accessToken(), a.accessToken()]);
      expect(tokens, ['access-2', 'access-2']);
      expect(fox.tokenCount, 2);
      expect(a.userName, 'Test Pilot');

      // Refresh refused: logged out.
      now = now.add(const Duration(hours: 2));
      fox.refreshAllowed = false;
      expect(await a.accessToken(), isNull);
      expect(a.isLoggedIn, isFalse);
      expect(store.value, isNull);
    });

    test('offline refresh keeps the login', () async {
      final a = auth();
      await a.login();
      now = now.add(const Duration(hours: 2));
      online = false;
      expect(await a.accessToken(), isNull);
      expect(a.isLoggedIn, isTrue);
      online = true;
      expect(await a.accessToken(), 'access-2');
    });

    test('wrong state, cancelled tab, missing client', () async {
      final wrongState = ChartFoxAuth(
        config: StaticServiceCredentials(chartFox: chartFoxClient),
        store: MemoryChartFoxTokenStore(),
        client: client,
        authenticate: (url, scheme) async =>
            '$scheme:/oauth/chartfox?code=good-code&state=forged',
      );
      await expectLater(
        wrongState.login(),
        throwsA(
          isA<ChartFoxAuthException>().having(
            (e) => e.error,
            'error',
            ChartFoxAuthError.failed,
          ),
        ),
      );
      final cancelled = ChartFoxAuth(
        config: StaticServiceCredentials(chartFox: chartFoxClient),
        store: MemoryChartFoxTokenStore(),
        client: client,
        authenticate: (url, scheme) async =>
            throw Exception('PlatformException(CANCELED, User canceled login)'),
      );
      await expectLater(
        cancelled.login(),
        throwsA(
          isA<ChartFoxAuthException>().having(
            (e) => e.error,
            'error',
            ChartFoxAuthError.cancelled,
          ),
        ),
      );
      final none = ChartFoxAuth(
        config: StaticServiceCredentials(),
        store: MemoryChartFoxTokenStore(),
      );
      expect(none.isAvailable, isFalse);
      await expectLater(
        none.login(),
        throwsA(
          isA<ChartFoxAuthException>().having(
            (e) => e.error,
            'error',
            ChartFoxAuthError.unavailable,
          ),
        ),
      );
    });
  });

  group('ChartFoxRepository', () {
    late AppDatabase db;
    late Directory dir;
    late ChartsRepository charts;
    late ChartFoxAuth a;
    late ChartFoxRepository repo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      dir = Directory.systemTemp.createTempSync('fsc_cf');
      charts = ChartsRepository(db, directory: () async => dir);
      a = auth();
      repo = ChartFoxRepository(
        db,
        a,
        charts,
        client: client,
        clock: () => now,
      );
    });
    tearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });

    test('needs a login', () async {
      await expectLater(
        repo.list('EDFE'),
        throwsA(
          isA<ChartFoxException>().having(
            (e) => e.error,
            'error',
            ChartFoxError.notLoggedIn,
          ),
        ),
      );
    });

    test('lists, caches and works offline', () async {
      await a.login();
      final list = await repo.list('edfe');
      expect(list.map((c) => c.name), [
        'NOTAM page',
        'VFR Approach Chart',
        'Aerodrome Chart',
      ]);
      expect(list.last.type, ChartFoxType.groundLayout);
      expect(list.last.type.category, ChartCategory.ground);
      expect(list.last.code, 'AD 2 EDFE 2-1');

      int listCalls() => fox.requests
          .where((r) => r.url.path == '/v2/airports/EDFE/charts')
          .length;
      await repo.list('EDFE');
      expect(listCalls(), 1, reason: 'cached for a week');
      now = now.add(const Duration(days: 8));
      online = false;
      expect(await repo.list('EDFE'), hasLength(3));
      online = true;
      await repo.list('EDFE', refresh: true);
      expect(listCalls(), 2);

      await expectLater(
        repo.list('XXXX'),
        throwsA(
          isA<ChartFoxException>().having(
            (e) => e.error,
            'error',
            ChartFoxError.notFound,
          ),
        ),
      );
    });

    test('opens charts as cached app charts and renews them', () async {
      await a.login();
      final list = await repo.list('EDFE');
      final aerodrome = list.firstWhere((c) => c.id == 'cf-1');
      final id = await repo.open(aerodrome);
      final chart = (await charts.byId(id))!;
      expect(chart.source, 'chartfox:cf-1');
      expect(chart.fileType, ChartFileType.pdf);
      expect(chart.category, ChartCategory.ground);
      expect(chart.airportIdent, 'EDFE');
      expect(await (await charts.file(chart)).readAsString(), '%PDF-1.4 fake');
      // The token never went to the file host.
      expect(
        fox.requests
            .where((r) => r.url.host == 'files.chartfox.org')
            .every((r) => !r.headers.containsKey('Authorization')),
        isTrue,
      );

      // Cached: no new download.
      int downloads() =>
          fox.requests.where((r) => r.url.host == 'files.chartfox.org').length;
      expect(await repo.open(aerodrome), id);
      expect(downloads(), 1);

      // Ink stays when the file is renewed after an AIRAC cycle.
      await charts.saveAnnotations(id, null, 0, '[]');
      now = now.add(const Duration(days: 29));
      expect(await repo.open(aerodrome), id);
      expect(downloads(), 2);
      expect(await charts.annotations(id, null), {0: '[]'});

      // Offline: the old copy opens.
      now = now.add(const Duration(days: 29));
      online = false;
      expect(await repo.open(aerodrome), id);
      online = true;

      final cached = await repo.watchCached(['EDFE']).first;
      expect(cached.keys, ['cf-1']);

      // A web page: its link, nothing stored.
      await expectLater(
        repo.open(list.firstWhere((c) => c.id == 'cf-3')),
        throwsA(
          isA<ChartFoxLink>().having(
            (e) => e.url.toString(),
            'url',
            'https://aip.example/notam.html',
          ),
        ),
      );
      expect(await charts.bySource('chartfox:cf-3'), isNull);
      // Without the link (older login): the hint.
      await expectLater(
        repo.open(
          const ChartFoxChart(
            id: 'cf-4',
            airport: 'EDFE',
            name: 'x',
            type: ChartFoxType.textual,
          ),
        ),
        throwsA(
          isA<ChartFoxException>().having(
            (e) => e.error,
            'error',
            ChartFoxError.noFile,
          ),
        ),
      );
    });
  });
}
