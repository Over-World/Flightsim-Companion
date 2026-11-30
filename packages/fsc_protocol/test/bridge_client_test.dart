import 'package:flutter_test/flutter_test.dart';
import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:fsc_protocol/testing.dart';

void main() {
  late FakeBridge bridge;
  setUp(() async => bridge = await FakeBridge.start());
  tearDown(() => bridge.stop());

  test('pairs, connects and sends commands', () async {
    await expectLater(
      BridgeClient.pair(
        host: '127.0.0.1',
        port: bridge.port,
        code: '000000',
        device: 'tab',
      ),
      throwsA(
        isA<BridgeRejected>().having(
          (e) => e.code,
          'code',
          BridgeErrorCode.badPairingCode,
        ),
      ),
    );
    final (token, first) = await BridgeClient.pair(
      host: '127.0.0.1',
      port: bridge.port,
      code: '123 456',
      device: 'Tab S9',
    );
    expect(token, FakeBridge.newToken);
    expect(first.welcome.bridgeName, 'Simpit');
    expect(bridge.paired, ['Tab S9']);
    await first.close();

    final c = await BridgeClient.connect(
      host: '127.0.0.1',
      port: bridge.port,
      token: token,
      device: 'Tab S9',
    );
    await c.statusChanges.first.timeout(
      const Duration(seconds: 2),
      onTimeout: () => c.status,
    );
    expect(c.status.state, SimState.connected);
    bridge.send(const SimSnapshot(latitude: 50, longitude: 8));
    expect((await c.snapshots.first).latitude, 50);
    expect(c.latest!.longitude, 8);

    expect(c.squawk('7800'), isFalse);
    expect(c.squawk('4711'), isTrue);
    expect(c.tune(SimRadio.com1, 118500, standby: true), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(bridge.commands, hasLength(2));
    expect((bridge.commands.first as Squawk).code, '4711');

    bridge.setStatus(const SimStatusMessage(state: SimState.noSim));
    await c.statusChanges.first;
    expect(c.latest, isNull);

    await bridge.dropClients();
    await c.done;
    expect(c.isOpen, isFalse);
  });

  test('unknown token and nobody listening', () async {
    await expectLater(
      BridgeClient.connect(
        host: '127.0.0.1',
        port: bridge.port,
        token: 'stale',
        device: 'x',
      ),
      throwsA(
        isA<BridgeRejected>().having(
          (e) => e.code,
          'code',
          BridgeErrorCode.unauthorized,
        ),
      ),
    );
    final port = bridge.port;
    await bridge.stop();
    await expectLater(
      BridgeClient.connect(
        host: '127.0.0.1',
        port: port,
        token: 'x',
        device: 'x',
      ),
      throwsA(isA<BridgeUnreachable>()),
    );
    bridge = await FakeBridge.start();
  });
}
