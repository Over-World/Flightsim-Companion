import 'dart:async';
import 'dart:io';

import 'messages.dart';
import 'sim_snapshot.dart';

/// The bridge can't be reached (not running, wrong address, firewall).
class BridgeUnreachable implements Exception {
  const BridgeUnreachable(this.reason);
  final String reason;

  @override
  String toString() => 'BridgeUnreachable($reason)';
}

/// The bridge answered but refused: unknown token, wrong pairing code or
/// another protocol version.
class BridgeRejected implements Exception {
  const BridgeRejected(this.code);
  final BridgeErrorCode code;

  @override
  String toString() => 'BridgeRejected(${code.name})';
}

/// A live connection to the desktop bridge (`/v1/live`).
class BridgeClient {
  BridgeClient._(this._socket);

  final WebSocket _socket;
  final _handshake = Completer<Welcome>();
  final _paired = Completer<String>();
  final _done = Completer<void>();
  final _status = StreamController<SimStatusMessage>.broadcast();
  final _snapshots = StreamController<SimSnapshot>.broadcast();

  late final Welcome welcome;
  SimStatusMessage status = const SimStatusMessage(state: SimState.noSim);
  SimSnapshot? latest;

  Stream<SimStatusMessage> get statusChanges => _status.stream;
  Stream<SimSnapshot> get snapshots => _snapshots.stream;

  /// Completes when the connection ends.
  Future<void> get done => _done.future;
  bool get isOpen => _socket.readyState == WebSocket.open;

  /// Opens a session with the [token] from pairing.
  static Future<BridgeClient> connect({
    required String host,
    required int port,
    required String token,
    required String device,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final c = await _open(host, port, timeout);
    c._send(Hello(token: token, device: device));
    await c._await(c._handshake.future, timeout);
    return c;
  }

  /// Pairs with the six-digit [code] shown by the bridge. Returns the token
  /// for later [connect]s and the open session.
  static Future<(String, BridgeClient)> pair({
    required String host,
    required int port,
    required String code,
    required String device,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final c = await _open(host, port, timeout);
    c._send(Pair(code: code.replaceAll(' ', ''), device: device));
    final token = await c._await(c._paired.future, timeout);
    await c._await(c._handshake.future, timeout);
    return (token, c);
  }

  static Future<BridgeClient> _open(
    String host,
    int port,
    Duration timeout,
  ) async {
    final WebSocket socket;
    try {
      socket = await WebSocket.connect(
        Uri(scheme: 'ws', host: host, port: port, path: '/v1/live').toString(),
      ).timeout(timeout);
    } on TimeoutException {
      throw const BridgeUnreachable('timeout');
    } on Object catch (e) {
      throw BridgeUnreachable('$e');
    }
    final c = BridgeClient._(socket);
    socket.listen(
      c._onMessage,
      onDone: c._finish,
      onError: (Object _) => c._finish(),
      cancelOnError: true,
    );
    return c;
  }

  Future<T> _await<T>(Future<T> f, Duration timeout) async {
    try {
      return await Future.any([
        f,
        done.then<T>((_) => throw const BridgeUnreachable('closed')),
      ]).timeout(timeout);
    } on TimeoutException {
      await close();
      throw const BridgeUnreachable('timeout');
    } on Object {
      await close();
      rethrow;
    }
  }

  void _onMessage(Object? data) {
    if (data is! String) return;
    switch (BridgeMessage.decode(data)) {
      case final Welcome w when !_handshake.isCompleted:
        welcome = w;
        _handshake.complete(w);
      case Paired(:final token) when !_paired.isCompleted:
        _paired.complete(token);
      case final BridgeError e
          when !_handshake.isCompleted && e.code != BridgeErrorCode.unsupported:
        final error = BridgeRejected(e.code);
        if (!_paired.isCompleted) _paired.completeError(error);
        _handshake.completeError(error);
        // Nobody may wait for these.
        _paired.future.ignore();
        _handshake.future.ignore();
      case final SimStatusMessage s:
        status = s;
        if (s.state != SimState.connected) latest = null;
        _status.add(s);
      case SnapshotMessage(:final snapshot):
        latest = snapshot;
        _snapshots.add(snapshot);
      default:
        break;
    }
  }

  void _finish() {
    if (_done.isCompleted) return;
    _done.complete();
    _status.close();
    _snapshots.close();
  }

  bool _send(BridgeMessage m) {
    if (!isOpen) return false;
    _socket.add(m.encode());
    return true;
  }

  /// `false` when the connection is gone. Whether the sim could do it shows
  /// in the next snapshot.
  bool tune(SimRadio radio, int khz, {required bool standby}) =>
      _send(Tune(radio, khz, standby: standby));
  bool swap(SimRadio radio) => _send(Swap(radio));
  bool squawk(String code) => isValidSquawk(code) && _send(Squawk(code));

  Future<void> close() async {
    await _socket.close(WebSocketStatus.normalClosure);
    _finish();
  }
}
