/// A fake desktop bridge on localhost for tests of bridge clients.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'fsc_protocol.dart';

/// Speaks the bridge protocol: token [goodToken] is paired, code
/// [pairingCode] pairs a new device and returns [newToken].
class FakeBridge {
  FakeBridge._(this._server);

  static const goodToken = 'good-token';
  static const newToken = 'new-token';
  static const pairingCode = '123456';

  static Future<FakeBridge> start({int port = 0}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    final fake = FakeBridge._(server);
    server.listen(fake._handle);
    return fake;
  }

  final HttpServer _server;
  final _sockets = <WebSocket>[];

  int get port => _server.port;

  SimStatusMessage status = const SimStatusMessage(
    state: SimState.connected,
    sim: SimKind.xplane,
    simVersion: '12.4.4',
  );

  /// Every command received after the handshake.
  final commands = <BridgeMessage>[];

  /// Procedures by ICAO for `/v1/procedures/{ICAO}`.
  final procedures = <String, Map<String, Object?>>{};

  /// Devices that paired here.
  final paired = <String>[];

  void setStatus(SimStatusMessage s) {
    status = s;
    _broadcast(s);
  }

  void send(SimSnapshot s) => _broadcast(SnapshotMessage(s));

  void _broadcast(BridgeMessage m) {
    for (final s in _sockets) {
      s.add(m.encode());
    }
  }

  Future<void> _handle(HttpRequest r) async {
    final path = r.uri.pathSegments;
    if (path.join('/') == 'v1/live' &&
        WebSocketTransformer.isUpgradeRequest(r)) {
      _session(await WebSocketTransformer.upgrade(r));
      return;
    }
    if (path.length == 3 && path[1] == 'procedures') {
      final ok =
          r.headers.value(HttpHeaders.authorizationHeader) ==
              'Bearer $goodToken' ||
          r.headers.value(HttpHeaders.authorizationHeader) ==
              'Bearer $newToken';
      final body = procedures[path[2].toUpperCase()];
      r.response.statusCode = !ok ? 401 : (body == null ? 404 : 200);
      r.response.write(jsonEncode(body ?? {'error': 'x'}));
      await r.response.close();
      return;
    }
    r.response.statusCode = 404;
    await r.response.close();
  }

  void _session(WebSocket socket) {
    var authed = false;
    void welcome() {
      authed = true;
      _sockets.add(socket);
      socket
        ..add(
          const Welcome(bridgeName: 'Simpit', bridgeVersion: '0.1.0').encode(),
        )
        ..add(status.encode());
    }

    socket.listen((data) {
      final m = BridgeMessage.decode(data as String);
      if (!authed) {
        switch (m) {
          case Hello(:final token) when token == goodToken || token == newToken:
            welcome();
          case Pair(:final code, :final device) when code == pairingCode:
            paired.add(device);
            socket.add(const Paired(newToken).encode());
            welcome();
          case Pair():
            socket.add(
              const BridgeError(BridgeErrorCode.badPairingCode).encode(),
            );
          default:
            socket.add(
              const BridgeError(BridgeErrorCode.unauthorized).encode(),
            );
            socket.close();
        }
        return;
      }
      if (m != null) commands.add(m);
    }, onDone: () => _sockets.remove(socket));
  }

  /// Drops every client, as if the PC went to sleep.
  Future<void> dropClients() async {
    for (final s in _sockets.toList()) {
      await s.close();
    }
    _sockets.clear();
  }

  Future<void> stop() async {
    await dropClients();
    await _server.close(force: true);
  }
}
