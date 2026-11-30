import 'dart:convert';

import 'sim_snapshot.dart';

/// Bumped on incompatible changes; both sides send theirs.
const protocolVersion = 1;

/// mDNS / DNS-SD service type the bridge advertises.
const bridgeServiceType = '_fsc-bridge._tcp';

/// Default port of the bridge: WebSocket `/v1/live`, HTTP `/v1/...`.
const defaultBridgePort = 8090;

enum SimKind { xplane, flightgear, msfs }

enum SimState {
  /// No simulator found (not running, or its API is switched off).
  noSim,

  /// The simulator runs but has no flight loaded.
  waitingForFlight,
  connected,
}

/// Why the bridge refused something.
enum BridgeErrorCode {
  /// No or an unknown token: pair first.
  unauthorized,

  /// Wrong or expired pairing code.
  badPairingCode,

  /// The simulator can't do this (e.g. no transponder dataref).
  unsupported,

  /// Unknown message or protocol version.
  protocol,
}

/// A message on the bridge WebSocket (`/v1/live`), as JSON text with a
/// `type` field. The tablet sends [Hello] or [Pair] first.
sealed class BridgeMessage {
  const BridgeMessage();

  String get type;
  Map<String, Object?> get fields;

  String encode() => jsonEncode({'type': type, ...fields});

  /// `null` for malformed or unknown messages.
  static BridgeMessage? decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final m = json;
    String? s(String k) => switch (m[k]) {
      final String v => v,
      _ => null,
    };
    int? i(String k) => switch (m[k]) {
      final num v => v.toInt(),
      _ => null,
    };
    try {
      return switch (s('type')) {
        'hello' => Hello(
          token: s('token') ?? '',
          device: s('device') ?? '',
          protocol: i('protocol') ?? 0,
        ),
        'pair' => Pair(code: s('code') ?? '', device: s('device') ?? ''),
        'tune' => switch (SimRadio.parse(s('radio') ?? '')) {
          final r? when i('khz') != null => Tune(
            r,
            i('khz')!,
            standby: m['standby'] == true,
          ),
          _ => null,
        },
        'swap' => switch (SimRadio.parse(s('radio') ?? '')) {
          final r? => Swap(r),
          null => null,
        },
        'squawk' => Squawk(s('code') ?? ''),
        'welcome' => Welcome(
          bridgeName: s('bridgeName') ?? '',
          bridgeVersion: s('bridgeVersion') ?? '',
          protocol: i('protocol') ?? 0,
        ),
        'paired' => Paired(s('token') ?? ''),
        'status' => SimStatusMessage(
          state: SimState.values.byName(s('state') ?? ''),
          sim: switch (s('sim')) {
            final k? => SimKind.values.byName(k),
            null => null,
          },
          simVersion: s('simVersion'),
        ),
        'snapshot' => switch (m['data']) {
          final Map<String, Object?> d => SnapshotMessage(
            SimSnapshot.fromJson(d),
          ),
          _ => null,
        },
        'error' => BridgeError(
          BridgeErrorCode.values.byName(s('code') ?? ''),
          s('message') ?? '',
        ),
        _ => null,
      };
    } on ArgumentError {
      // Unknown enum value from a newer peer.
      return null;
    }
  }
}

// --- Tablet → bridge -------------------------------------------------------

/// Opens a session with the token from pairing.
class Hello extends BridgeMessage {
  const Hello({
    required this.token,
    required this.device,
    this.protocol = protocolVersion,
  });

  final String token;
  final String device;
  final int protocol;

  @override
  String get type => 'hello';
  @override
  Map<String, Object?> get fields => {
    'token': token,
    'device': device,
    'protocol': protocol,
  };
}

/// Pairs with the code shown in the bridge window; answered by [Paired].
class Pair extends BridgeMessage {
  const Pair({required this.code, required this.device});

  final String code;
  final String device;

  @override
  String get type => 'pair';
  @override
  Map<String, Object?> get fields => {'code': code, 'device': device};
}

class Tune extends BridgeMessage {
  const Tune(this.radio, this.khz, {required this.standby});

  final SimRadio radio;
  final int khz;
  final bool standby;

  @override
  String get type => 'tune';
  @override
  Map<String, Object?> get fields => {
    'radio': radio.id,
    'khz': khz,
    'standby': standby,
  };
}

class Swap extends BridgeMessage {
  const Swap(this.radio);

  final SimRadio radio;

  @override
  String get type => 'swap';
  @override
  Map<String, Object?> get fields => {'radio': radio.id};
}

class Squawk extends BridgeMessage {
  const Squawk(this.code);

  /// Four digits 0–7.
  final String code;

  @override
  String get type => 'squawk';
  @override
  Map<String, Object?> get fields => {'code': code};
}

// --- Bridge → tablet -------------------------------------------------------

class Welcome extends BridgeMessage {
  const Welcome({
    required this.bridgeName,
    required this.bridgeVersion,
    this.protocol = protocolVersion,
  });

  /// Shown on the tablet, e.g. the PC's host name.
  final String bridgeName;
  final String bridgeVersion;
  final int protocol;

  @override
  String get type => 'welcome';
  @override
  Map<String, Object?> get fields => {
    'bridgeName': bridgeName,
    'bridgeVersion': bridgeVersion,
    'protocol': protocol,
  };
}

/// The token to send in every later [Hello].
class Paired extends BridgeMessage {
  const Paired(this.token);

  final String token;

  @override
  String get type => 'paired';
  @override
  Map<String, Object?> get fields => {'token': token};
}

class SimStatusMessage extends BridgeMessage {
  const SimStatusMessage({required this.state, this.sim, this.simVersion});

  final SimState state;
  final SimKind? sim;
  final String? simVersion;

  @override
  String get type => 'status';
  @override
  Map<String, Object?> get fields => {
    'state': state.name,
    'sim': ?sim?.name,
    'simVersion': ?simVersion,
  };
}

class SnapshotMessage extends BridgeMessage {
  const SnapshotMessage(this.snapshot);

  final SimSnapshot snapshot;

  @override
  String get type => 'snapshot';
  @override
  Map<String, Object?> get fields => {'data': snapshot.toJson()};
}

class BridgeError extends BridgeMessage {
  const BridgeError(this.code, [this.message = '']);

  final BridgeErrorCode code;
  final String message;

  @override
  String get type => 'error';
  @override
  Map<String, Object?> get fields => {'code': code.name, 'message': message};
}

// --- Pairing ---------------------------------------------------------------

/// What the bridge's QR code holds:
/// `fscbridge://192.168.1.20:8090/pair?code=123456&name=Simpit`.
class PairingInfo {
  const PairingInfo({
    required this.host,
    required this.port,
    required this.code,
    this.name = '',
  });

  final String host;
  final int port;
  final String code;
  final String name;

  Uri toUri() => Uri(
    scheme: 'fscbridge',
    host: host,
    port: port,
    path: '/pair',
    queryParameters: {'code': code, if (name.isNotEmpty) 'name': name},
  );

  /// `null` if [text] isn't a bridge pairing code.
  static PairingInfo? parse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null ||
        uri.scheme != 'fscbridge' ||
        uri.host.isEmpty ||
        uri.path != '/pair') {
      return null;
    }
    final code = uri.queryParameters['code'];
    if (code == null || code.isEmpty) return null;
    return PairingInfo(
      host: uri.host,
      port: uri.hasPort ? uri.port : defaultBridgePort,
      code: code,
      name: uri.queryParameters['name'] ?? '',
    );
  }
}
