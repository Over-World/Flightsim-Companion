import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:fsc_protocol/fsc_protocol.dart';

import '../../core/settings.dart';
import '../../data/sim/bridge_token_store.dart';

/// What the app needs from a live simulator connection (through the
/// desktop bridge).
abstract interface class SimSession {
  /// The PC's name as the bridge reports it.
  String get bridgeName;

  /// The simulator behind the bridge, and whether it has a flight.
  SimStatusMessage get simStatus;
  Stream<SimStatusMessage> get simStatusChanges;
  Stream<SimSnapshot> get snapshots;

  /// Completes when the connection ends.
  Future<Object?> get done;
  bool tune(SimRadio radio, int khz, {required bool standby});
  bool swap(SimRadio radio);

  /// Sets the transponder code (four digits 0–7).
  bool squawk(String code);
  Future<void> close();
}

/// Where the paired bridge is.
class BridgeTarget {
  const BridgeTarget(this.host, this.port, this.token);

  final String host;
  final int port;
  final String token;
}

typedef SimConnector = Future<SimSession> Function(BridgeTarget target);

/// Name this device reports to the bridge.
const bridgeDeviceName = 'Flightsim Companion';

class _BridgeSession implements SimSession {
  _BridgeSession(this._client);

  final BridgeClient _client;

  @override
  String get bridgeName => _client.welcome.bridgeName;
  @override
  SimStatusMessage get simStatus => _client.status;
  @override
  Stream<SimStatusMessage> get simStatusChanges => _client.statusChanges;
  @override
  Stream<SimSnapshot> get snapshots => _client.snapshots;
  @override
  Future<Object?> get done => _client.done;
  @override
  bool tune(SimRadio radio, int khz, {required bool standby}) =>
      _client.tune(radio, khz, standby: standby);
  @override
  bool swap(SimRadio radio) => _client.swap(radio);
  @override
  bool squawk(String code) => _client.squawk(code);
  @override
  Future<void> close() => _client.close();
}

Future<SimSession> connectBridge(BridgeTarget t) async => _BridgeSession(
  await BridgeClient.connect(
    host: t.host,
    port: t.port,
    token: t.token,
    device: bridgeDeviceName,
  ),
);

enum SimStatus {
  /// Not paired with a bridge, or live connection switched off.
  off,
  connecting,

  /// The bridge doesn't answer; retrying.
  unreachable,

  /// The bridge no longer knows this tablet: pair again.
  unpaired,

  /// The bridge runs, but no simulator.
  noSim,

  /// The simulator runs but has no flight loaded yet.
  waitingForFlight,
  connected,
}

/// The app-wide live connection to the simulator through the paired
/// desktop bridge. Reconnects on its own when the PC or the network comes
/// back.
class SimController extends ChangeNotifier {
  SimController({
    required this._settings,
    required this._tokens,
    this._connector = connectBridge,
    this.retryDelay = const Duration(seconds: 5),
  }) {
    _settings.addListener(_onSettings);
    _onSettings();
  }

  final SettingsController _settings;
  final BridgeTokenStore _tokens;
  final SimConnector _connector;

  final Duration retryDelay;

  SimStatus _status = SimStatus.off;
  SimSession? _session;
  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _retry;
  String? _target;
  SimSnapshot? _snapshot;
  DateTime _lastNotify = DateTime(0);
  Timer? _notifyTimer;
  var _generation = 0;
  bool _disposed = false;

  final _snapshots = StreamController<SimSnapshot>.broadcast();

  SimStatus get status => _status;
  bool get isConnected => _status == SimStatus.connected;
  String? get bridgeName => _session?.bridgeName;

  /// The simulator and its version while the bridge is connected.
  SimStatusMessage? get simStatus => _session?.simStatus;

  /// Latest values while connected.
  SimSnapshot? get snapshot => isConnected ? _snapshot : null;

  /// Every snapshot (10 Hz); listeners get no rebuild throttling.
  Stream<SimSnapshot> get snapshots => _snapshots.stream;

  void _onSettings() {
    final host = _settings.bridgeHost;
    final target = _settings.simLive && host.isNotEmpty
        ? '$host:${_settings.bridgePort}#${_settings.bridgePairing}'
        : null;
    if (target == _target) return;
    _target = target;
    _restart();
  }

  Future<void> _restart() async {
    final generation = ++_generation;
    _retry?.cancel();
    await _drop();
    if (_target == null) {
      _set(SimStatus.off);
      return;
    }
    await _connect(generation);
  }

  Future<void> _drop() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    final s = _session;
    _session = null;
    _snapshot = null;
    await s?.close();
  }

  Future<void> _connect(int generation) async {
    if (_disposed || generation != _generation) return;
    if (_status == SimStatus.off || _status == SimStatus.unpaired) {
      _set(SimStatus.connecting);
    }
    final token = await _tokens.read();
    if (_disposed || generation != _generation) return;
    if (token == null) {
      _set(SimStatus.unpaired);
      return;
    }
    final SimSession session;
    try {
      session = await _connector(
        BridgeTarget(_settings.bridgeHost, _settings.bridgePort, token),
      );
    } on Object catch (e) {
      if (_disposed || generation != _generation) return;
      if (e is BridgeRejected) {
        // A new pairing is needed; retrying won't help.
        _set(SimStatus.unpaired);
        return;
      }
      _set(SimStatus.unreachable);
      _retry = Timer(retryDelay, () => _connect(generation));
      return;
    }
    if (_disposed || generation != _generation) {
      await session.close();
      return;
    }
    _session = session;
    _subscriptions
      ..add(session.snapshots.listen(_onSnapshot))
      ..add(session.simStatusChanges.listen(_onSimStatus));
    _onSimStatus(session.simStatus);
    session.done.then((_) async {
      if (_disposed || generation != _generation || _session != session) {
        return;
      }
      await _drop();
      _set(SimStatus.connecting);
      _retry = Timer(retryDelay, () => _connect(generation));
    });
  }

  void _onSimStatus(SimStatusMessage s) {
    if (s.state != SimState.connected) _snapshot = null;
    _set(switch (s.state) {
      SimState.connected => SimStatus.connected,
      SimState.waitingForFlight => SimStatus.waitingForFlight,
      SimState.noSim => SimStatus.noSim,
    });
    // A new sim version or name shows without a status change too.
    notifyListeners();
  }

  void _onSnapshot(SimSnapshot s) {
    _snapshot = s;
    _snapshots.add(s);
    // Widgets don't need 10 Hz: at most every 250 ms, but the last
    // snapshot always gets through (X-Plane goes quiet when paused).
    final wait = 250 - DateTime.now().difference(_lastNotify).inMilliseconds;
    if (wait <= 0) {
      _notifyNow();
    } else {
      _notifyTimer ??= Timer(Duration(milliseconds: wait), _notifyNow);
    }
  }

  void _notifyNow() {
    _notifyTimer?.cancel();
    _notifyTimer = null;
    _lastNotify = DateTime.now();
    notifyListeners();
  }

  void _set(SimStatus s) {
    if (_status == s) return;
    _status = s;
    notifyListeners();
  }

  /// Tunes [radio]; `false` when not connected.
  bool tune(SimRadio radio, int khz, {required bool standby}) =>
      _session?.tune(radio, khz, standby: standby) ?? false;

  bool swap(SimRadio radio) => _session?.swap(radio) ?? false;

  bool squawk(String code) => _session?.squawk(code) ?? false;

  /// Try again now instead of waiting for the next retry.
  void reconnect() {
    if (_target != null && !isConnected) _restart();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _retry?.cancel();
    _notifyTimer?.cancel();
    _settings.removeListener(_onSettings);
    _drop();
    _snapshots.close();
    super.dispose();
  }
}
