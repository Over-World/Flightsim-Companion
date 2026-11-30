import 'package:flutter_test/flutter_test.dart';
import 'package:fsc_protocol/fsc_protocol.dart';

void main() {
  BridgeMessage? roundTrip(BridgeMessage m) => BridgeMessage.decode(m.encode());

  test('snapshot round trip leaves nothing out', () {
    final s = SimSnapshot(
      latitude: 49.96,
      longitude: 8.64,
      altitudeFt: 3500,
      aglFt: 3100,
      groundSpeedKt: 98,
      trackTrue: 271,
      headingTrue: 268,
      headingMagnetic: 265,
      iasKt: 95,
      verticalSpeedFpm: -500,
      gLoad: 1.02,
      onGround: false,
      paused: true,
      fuelKg: 80,
      engineRunning: true,
      parkingBrake: true,
      aircraftIcao: 'C172',
      transponderCode: 7000,
      radios: {
        SimRadio.com1: RadioTuning(active: 118500, standby: 121500),
        SimRadio.nav2: RadioTuning(active: 114200),
      },
    );
    final m = roundTrip(SnapshotMessage(s))! as SnapshotMessage;
    final b = m.snapshot;
    expect(b.toJson(), s.toJson());
    expect(b.onGround, isFalse);
    expect(b.radios[SimRadio.com1]!.standby, 121500);
    expect(b.radios[SimRadio.nav2]!.standby, isNull);
    expect(b.transponderCode, 7000);

    // Defaults: an empty snapshot is on the ground.
    final empty = SimSnapshot.fromJson(const {});
    expect(empty.onGround, isTrue);
    expect(empty.hasPosition, isFalse);
  });

  test('tablet messages', () {
    final hello =
        roundTrip(const Hello(token: 't0k', device: 'Tab S9'))! as Hello;
    expect(hello.token, 't0k');
    expect(hello.device, 'Tab S9');
    expect(hello.protocol, protocolVersion);

    final pair = roundTrip(const Pair(code: '123456', device: 'x'))! as Pair;
    expect(pair.code, '123456');

    final tune =
        roundTrip(const Tune(SimRadio.nav1, 114200, standby: true))! as Tune;
    expect(tune.radio, SimRadio.nav1);
    expect(tune.khz, 114200);
    expect(tune.standby, isTrue);

    expect(
      (roundTrip(const Swap(SimRadio.com2))! as Swap).radio,
      SimRadio.com2,
    );
    expect((roundTrip(const Squawk('4711'))! as Squawk).code, '4711');
  });

  test('bridge messages', () {
    final w =
        roundTrip(const Welcome(bridgeName: 'Simpit', bridgeVersion: '0.1.0'))!
            as Welcome;
    expect(w.bridgeName, 'Simpit');
    expect((roundTrip(const Paired('abc'))! as Paired).token, 'abc');

    final st =
        roundTrip(
              const SimStatusMessage(
                state: SimState.connected,
                sim: SimKind.xplane,
                simVersion: '12.4.4',
              ),
            )!
            as SimStatusMessage;
    expect(st.state, SimState.connected);
    expect(st.sim, SimKind.xplane);
    expect(st.simVersion, '12.4.4');
    final none =
        roundTrip(const SimStatusMessage(state: SimState.noSim))!
            as SimStatusMessage;
    expect(none.sim, isNull);

    final e =
        roundTrip(
              const BridgeError(BridgeErrorCode.unauthorized, 'pair first'),
            )!
            as BridgeError;
    expect(e.code, BridgeErrorCode.unauthorized);
    expect(e.message, 'pair first');
  });

  test('malformed and unknown messages are null', () {
    for (final text in [
      'nonsense',
      '[1, 2]',
      '{"type": "launch_missiles"}',
      '{"type": "tune", "radio": "com9x", "khz": 1}',
      '{"type": "tune", "radio": "com1"}',
      '{"type": "status", "state": "exploded"}',
      '{"type": "snapshot"}',
    ]) {
      expect(BridgeMessage.decode(text), isNull, reason: text);
    }
  });

  test('pairing URI for the QR code', () {
    const p = PairingInfo(
      host: '192.168.188.21',
      port: 8090,
      code: '123456',
      name: 'Simpit PC',
    );
    final text = p.toUri().toString();
    expect(text, startsWith('fscbridge://192.168.188.21:8090/pair?'));
    final back = PairingInfo.parse(text)!;
    expect(back.host, '192.168.188.21');
    expect(back.port, 8090);
    expect(back.code, '123456');
    expect(back.name, 'Simpit PC');
    expect(
      PairingInfo.parse('fscbridge://pc/pair?code=1')!.port,
      defaultBridgePort,
    );
    expect(PairingInfo.parse('https://example.com/pair?code=1'), isNull);
    expect(PairingInfo.parse('fscbridge://pc/pair'), isNull);
    expect(PairingInfo.parse('fscbridge://pc/other?code=1'), isNull);
  });

  test('radio names', () {
    expect(SimRadio.parse('COM1'), SimRadio.com1);
    expect(SimRadio.parse('adf1'), SimRadio.adf1);
    expect(SimRadio.parse('xpdr'), isNull);
    expect(SimRadio.nav2.id, 'nav2');
  });
}
