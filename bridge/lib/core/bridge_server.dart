import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fsc_protocol/fsc_protocol.dart';

import 'pairing.dart';
import 'procedure_source.dart';
import 'sim_adapter.dart';

/// A tablet connected right now.
class ConnectedClient {
  ConnectedClient(this.deviceId, this.device, this.address);

  final String deviceId;
  final String device;
  final String address;
  final DateTime since = DateTime.now();
}

/// The bridge's server on the LAN:
/// - `GET /v1` – name, version, protocol (no token needed)
/// - `GET /v1/live` – WebSocket, see `BridgeMessage`; the first message is
///   `Hello` (token) or `Pair` (code from the bridge window)
/// - `GET /v1/procedures/{ICAO}` – needs `Authorization: Bearer <token>`
class BridgeServer {
  BridgeServer({
    required this.sim,
    required this.pairing,
    required this.name,
    required this.version,
    this.procedures,
    this.helloTimeout = const Duration(seconds: 10),
  });

  final SimAdapter sim;
  final PairingStore pairing;
  final String name;
  final String version;

  /// `null` until an X-Plane folder is known.
  ProcedureSource? Function()? procedures;
  final Duration helloTimeout;

  HttpServer? _server;
  final _clients = <ConnectedClient>[];
  final _sockets = <WebSocket>{};
  final _clientChanges = StreamController<void>.broadcast();

  List<ConnectedClient> get clients => List.unmodifiable(_clients);
  Stream<void> get clientChanges => _clientChanges.stream;
  int? get port => _server?.port;

  Future<void> start({
    int port = defaultBridgePort,
    InternetAddress? address,
  }) async {
    _server = await HttpServer.bind(address ?? InternetAddress.anyIPv4, port);
    _server!.listen(_handle);
  }

  Future<void> stop() async {
    for (final s in _sockets.toList()) {
      await s.close(WebSocketStatus.goingAway);
    }
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> dispose() async {
    await stop();
    await _clientChanges.close();
  }

  Future<void> _handle(HttpRequest request) async {
    final segments = request.uri.pathSegments;
    try {
      if (segments.length == 2 &&
          segments[0] == 'v1' &&
          segments[1] == 'live' &&
          WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        final address = request.connectionInfo?.remoteAddress.address ?? '';
        unawaited(_session(socket, address));
        return;
      }
      if (request.method != 'GET') {
        return await _json(request, 405, {'error': 'method'});
      }
      if (segments.length == 1 && segments[0] == 'v1') {
        return await _json(request, 200, {
          'name': name,
          'version': version,
          'protocol': protocolVersion,
        });
      }
      if (segments.length == 3 &&
          segments[0] == 'v1' &&
          segments[1] == 'procedures') {
        final auth = request.headers.value(HttpHeaders.authorizationHeader);
        final token = auth != null && auth.startsWith('Bearer ')
            ? auth.substring(7)
            : '';
        if (await pairing.verify(token) == null) {
          return await _json(request, 401, {'error': 'unauthorized'});
        }
        final source = procedures?.call();
        if (source == null || !source.isValid) {
          return await _json(request, 503, {'error': 'noData'});
        }
        final body = await source.procedures(segments[2]);
        return body == null
            ? await _json(request, 404, {'error': 'notFound'})
            : await _json(request, 200, body);
      }
      return await _json(request, 404, {'error': 'notFound'});
    } on Object {
      try {
        await _json(request, 500, {'error': 'internal'});
      } on Object {
        // The response may already be gone.
      }
    }
  }

  Future<void> _json(HttpRequest r, int status, Object body) async {
    r.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await r.response.close();
  }

  Future<void> _session(WebSocket socket, String address) async {
    _sockets.add(socket);
    void send(BridgeMessage m) {
      if (socket.readyState == WebSocket.open) socket.add(m.encode());
    }

    final subscriptions = <StreamSubscription<Object?>>[];
    ConnectedClient? client;
    final timeout = Timer(helloTimeout, () {
      if (client == null) socket.close(WebSocketStatus.policyViolation);
    });

    void authenticated(PairedDevice device) {
      timeout.cancel();
      client = ConnectedClient(device.id, device.name, address);
      _clients.add(client!);
      _clientChanges.add(null);
      send(Welcome(bridgeName: name, bridgeVersion: version));
      send(sim.status);
      if (sim.latest case final s?) send(SnapshotMessage(s));
      subscriptions
        ..add(sim.statusChanges.listen(send))
        ..add(sim.snapshots.listen((s) => send(SnapshotMessage(s))))
        // A revoked device is disconnected right away.
        ..add(
          pairing.changes.listen((_) {
            if (!pairing.devices.any((d) => d.id == device.id)) {
              socket.close(WebSocketStatus.policyViolation);
            }
          }),
        );
    }

    await for (final data in socket) {
      if (data is! String) continue;
      final message = BridgeMessage.decode(data);
      if (client == null) {
        switch (message) {
          case Hello(:final token, :final protocol):
            if (protocol != protocolVersion) {
              send(const BridgeError(BridgeErrorCode.protocol));
              await socket.close(WebSocketStatus.policyViolation);
              break;
            }
            final device = await pairing.verify(token);
            if (device == null) {
              send(const BridgeError(BridgeErrorCode.unauthorized));
              await socket.close(WebSocketStatus.policyViolation);
            } else {
              authenticated(device);
            }
          case Pair(:final code, :final device):
            final token = await pairing.redeem(code, device);
            if (token == null) {
              send(const BridgeError(BridgeErrorCode.badPairingCode));
            } else {
              send(Paired(token));
              authenticated((await pairing.verify(token))!);
            }
          default:
            send(const BridgeError(BridgeErrorCode.unauthorized));
        }
        continue;
      }
      final ok = switch (message) {
        Tune(:final radio, :final khz, :final standby) => sim.tune(
          radio,
          khz,
          standby: standby,
        ),
        Swap(:final radio) => sim.swap(radio),
        Squawk(:final code) => sim.squawk(code),
        _ => null,
      };
      if (ok == null) {
        send(const BridgeError(BridgeErrorCode.protocol));
      } else if (!ok) {
        send(const BridgeError(BridgeErrorCode.unsupported));
      }
    }

    timeout.cancel();
    for (final s in subscriptions) {
      await s.cancel();
    }
    _sockets.remove(socket);
    if (client != null) {
      _clients.remove(client);
      if (!_clientChanges.isClosed) _clientChanges.add(null);
    }
  }
}
