import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:fsc_bridge/core/bridge_server.dart';
import 'package:fsc_bridge/core/pairing.dart';
import 'package:fsc_bridge/core/procedure_source.dart';
import 'package:fsc_bridge/core/sim_adapter.dart';
import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:fsc_xplane/testing.dart';

/// Collects a WebSocket's messages so tests can wait for one.
class Peer {
  Peer(this.socket) {
    socket.listen((d) {
      final m = BridgeMessage.decode(d as String);
      if (m != null) {
        received.add(m);
        _messages.add(m);
      }
    }, onDone: () => _closed.complete());
  }

  final WebSocket socket;
  final _messages = StreamController<BridgeMessage>.broadcast();
  final _closed = Completer<void>();
  final received = <BridgeMessage>[];

  Future<void> get closed => _closed.future;

  Future<T> next<T extends BridgeMessage>({bool Function(T)? where}) {
    for (final m in received) {
      if (m is T && (where == null || where(m))) {
        received.remove(m);
        return Future.value(m);
      }
    }
    return _messages.stream
        .where((m) => m is T && (where == null || where(m)))
        .cast<T>()
        .first
        .timeout(const Duration(seconds: 5))
        .then((m) {
          received.remove(m);
          return m;
        });
  }

  void send(BridgeMessage m) => socket.add(m.encode());
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('fsc_bridge'));
  tearDown(() => dir.deleteSync(recursive: true));

  group('PairingStore', () {
    test('codes, tokens, persistence and revoking', () async {
      var now = DateTime(2026, 12, 1, 12);
      final file = File('${dir.path}/pairing.json');
      final store = PairingStore(file, clock: () => now, random: Random(1));
      await store.load();
      final code = store.code;
      expect(code, matches(RegExp(r'^\d{6}$')));
      expect(await store.redeem('000000', 'x'), isNull);
      final token = (await store.redeem(code, 'Tab S9'))!;
      expect(store.code, isNot(code), reason: 'a code works once');
      expect(store.devices.single.name, 'Tab S9');
      expect(file.readAsStringSync(), isNot(contains(token)));

      final again = PairingStore(file);
      await again.load();
      expect((await again.verify(token))!.name, 'Tab S9');
      expect(await again.verify('wrong'), isNull);
      await again.revoke(again.devices.single.id);
      expect(await again.verify(token), isNull);

      // Expiry and too many wrong tries give a new code.
      final c1 = store.code;
      now = now.add(const Duration(minutes: 11));
      expect(store.code, isNot(c1));
      final c2 = store.code;
      for (var i = 0; i < 5; i++) {
        await store.redeem('x', 'y');
      }
      expect(store.code, isNot(c2));
      await store.dispose();
      await again.dispose();
    });
  });

  group('BridgeServer with X-Plane', () {
    late FakeXPlane xp;
    late XPlaneAdapter sim;
    late PairingStore pairing;
    late BridgeServer server;

    setUp(() async {
      xp = await FakeXPlane.start(parkedAtEgelsbach());
      sim = XPlaneAdapter(
        port: xp.port,
        retryDelay: const Duration(milliseconds: 100),
      );
      pairing = PairingStore(File('${dir.path}/pairing.json'));
      await pairing.load();
      server = BridgeServer(
        sim: sim,
        pairing: pairing,
        name: 'Simpit',
        version: '0.1.0',
        procedures: () => ProcedureSource(_fakeXPlaneFolder(dir)),
      );
      await server.start(port: 0, address: InternetAddress.loopbackIPv4);
      await sim.start();
    });
    tearDown(() async {
      await server.dispose();
      await sim.stop();
      await xp.stop();
      await pairing.dispose();
    });

    Future<Peer> connect() async =>
        Peer(await WebSocket.connect('ws://127.0.0.1:${server.port}/v1/live'));

    test('pair, live values, commands, reconnect with token', () async {
      final info = jsonDecode(
        await (await HttpClient().get(
          '127.0.0.1',
          server.port!,
          '/v1',
        )).close().then((r) => r.transform(utf8.decoder).join()),
      );
      expect(info, {'name': 'Simpit', 'version': '0.1.0', 'protocol': 1});

      // Unknown token: refused.
      final stranger = await connect();
      stranger.send(const Hello(token: 'nope', device: 'x'));
      expect(
        (await stranger.next<BridgeError>()).code,
        BridgeErrorCode.unauthorized,
      );
      await stranger.closed;

      // Wrong code, then the right one.
      final tab = await connect();
      tab.send(const Pair(code: '000000', device: 'Tab S9'));
      final e = await tab.next<BridgeError>();
      expect(e.code, BridgeErrorCode.badPairingCode);
      tab.send(Pair(code: pairing.code, device: 'Tab S9'));
      final token = (await tab.next<Paired>()).token;
      expect((await tab.next<Welcome>()).bridgeName, 'Simpit');
      await tab.next<SimStatusMessage>(
        where: (s) => s.state == SimState.connected,
      );
      final snap = await tab.next<SnapshotMessage>();
      expect(snap.snapshot.aircraftIcao, 'C172');
      expect(server.clients.single.device, 'Tab S9');

      tab.send(const Tune(SimRadio.com1, 118500, standby: true));
      tab.send(const Squawk('4711'));
      await tab.next<SnapshotMessage>(
        where: (m) => m.snapshot.transponderCode == 4711,
      );
      expect(
        xp.writes,
        contains((
          'sim/cockpit2/radios/actuators/com1_standby_frequency_hz_833',
          118500,
        )),
      );
      tab.send(const Squawk('7800'));
      expect((await tab.next<BridgeError>()).code, BridgeErrorCode.unsupported);
      await tab.socket.close();

      // Later sessions use the token.
      final again = await connect();
      again.send(Hello(token: token, device: 'Tab S9'));
      await again.next<Welcome>();

      // Revoking disconnects.
      await pairing.revoke(pairing.devices.single.id);
      await again.closed;
    });

    test('the app-side BridgeClient talks to the real server', () async {
      final (token, c) = await BridgeClient.pair(
        host: '127.0.0.1',
        port: server.port!,
        code: pairing.code,
        device: 'Pixel Tablet',
      );
      expect(c.welcome.bridgeName, 'Simpit');
      await _until(() => c.latest != null);
      expect(c.status.state, SimState.connected);
      expect(c.latest!.aircraftIcao, 'C172');
      expect(c.squawk('2000'), isTrue);
      await c.snapshots
          .firstWhere((s) => s.transponderCode == 2000)
          .timeout(const Duration(seconds: 5));
      await c.close();

      final again = await BridgeClient.connect(
        host: '127.0.0.1',
        port: server.port!,
        token: token,
        device: 'Pixel Tablet',
      );
      expect(again.welcome.bridgeVersion, '0.1.0');
      await again.close();
      await expectLater(
        BridgeClient.connect(
          host: '127.0.0.1',
          port: server.port!,
          token: 'nope',
          device: 'x',
        ),
        throwsA(isA<BridgeRejected>()),
      );
    });

    test('procedures need a token', () async {
      Future<(int, Object?)> get(String path, [String? token]) async {
        final req = await HttpClient().get('127.0.0.1', server.port!, path);
        if (token != null) {
          req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        }
        final res = await req.close();
        return (
          res.statusCode,
          jsonDecode(await res.transform(utf8.decoder).join()),
        );
      }

      expect((await get('/v1/procedures/EDXX')).$1, 401);
      final token = (await pairing.redeem(pairing.code, 'tab'))!;
      final (status, body) = await get('/v1/procedures/edxx', token);
      expect(status, 200);
      body as Map;
      expect(body['airport'], 'EDXX');
      expect(body['source'], 'custom');
      expect(body['airac'], '2611');
      expect(body['fixes'], {
        'RW09': [50.5, 8.5],
        'AAA/ED': [51.0, 9.0],
        'VVV/ED': [50.2, 8.2],
      });
      expect((await get('/v1/procedures/EDYY', token)).$1, 404);
      expect((await get('/v1/procedures/../../etc', token)).$1, 404);
    });

    test('X-Plane going away and coming back', () async {
      await _until(() => sim.status.state == SimState.connected);
      final port = xp.port;
      await xp.stop();
      await _until(() => sim.status.state == SimState.noSim);
      xp = await FakeXPlane.startOn(port, parkedAtEgelsbach());
      await _until(() => sim.status.state == SimState.connected);
      expect(sim.status.simVersion, isNotNull);
    });
  });

  test('DMS coordinates', () {
    expect(ProcedureSource.dms('N50015742'), closeTo(50.032617, 1e-6));
    expect(ProcedureSource.dms('W008320467'), closeTo(-8.534631, 1e-6));
    expect(ProcedureSource.dms('X1'), isNull);
  });

  test('X-Plane folder from its install file', () {
    final home = Directory('${dir.path}/home')..createSync();
    final xp = Directory('${dir.path}/X-Plane 12/Resources')
      ..createSync(recursive: true);
    final installFile = Platform.isWindows
        ? File('${dir.path}/local/x-plane_install_12.txt')
        : Platform.isMacOS
        ? File('${home.path}/Library/Preferences/x-plane_install_12.txt')
        : File('${home.path}/.x-plane/x-plane_install_12.txt');
    installFile
      ..createSync(recursive: true)
      ..writeAsStringSync('/does/not/exist/\n${xp.parent.path}/\n');
    expect(
      detectXPlaneFolders(
        environment: {'HOME': home.path, 'LOCALAPPDATA': '${dir.path}/local'},
      ),
      [xp.parent.path],
    );
  });
}

Future<void> _until(bool Function() condition) async {
  final end = DateTime.now().add(const Duration(seconds: 5));
  while (!condition()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Made-up X-Plane folder: default data plus a Custom Data override.
String _fakeXPlaneFolder(Directory dir) {
  final root = '${dir.path}/xp';
  if (Directory(root).existsSync()) return root;
  void write(String path, String text) => File('$root/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
  write(
    'Resources/default data/earth_fix.dat',
    'I\n1200 Version - data cycle 2406\n\n 50.0 8.0 AAA EDXX ED 1 AAA\n99\n',
  );
  write(
    'Custom Data/earth_fix.dat',
    'I\n1200 Version - data cycle 2611\n\n 51.0 9.0 AAA EDXX ED 1 AAA\n99\n',
  );
  write(
    'Resources/default data/earth_nav.dat',
    'I\n1200 Version\n\n 3  50.2 8.2 300 11420 130 2.0 VVV ENRT ED TEST VOR\n99\n',
  );
  const sid =
      'SID:010,1,TST1A,RW09,AAA,ED,P,C,E   , ,   ,IF, , , , , ,      ,    ,    ,    ,    , ,     ,     ,     , ,   ,    ,   , , , , , , , , ;';
  const sid2 =
      'SID:020,1,TST1A,RW09,VVV,ED,D, ,V   , ,   ,TF, , , , , ,      ,    ,    ,    ,    , ,     ,     ,     , ,   ,    ,   , , , , , , , , ;';
  write('Resources/default data/CIFP/EDXX.dat', 'old');
  write(
    'Custom Data/CIFP/EDXX.dat',
    '$sid\n$sid2\nRWY:RW09,     ,      ,00500, ,IXX ,3,   ;N50300000,E008300000,0000;\n',
  );
  return root;
}
