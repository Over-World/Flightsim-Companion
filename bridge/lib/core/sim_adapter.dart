import 'dart:async';

import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:fsc_xplane/fsc_xplane.dart';

/// One simulator behind the bridge. Connects on [start] and keeps
/// reconnecting until [stop].
abstract class SimAdapter {
  SimKind get kind;

  SimStatusMessage get status;
  Stream<SimStatusMessage> get statusChanges;

  /// Latest values while connected.
  SimSnapshot? get latest;
  Stream<SimSnapshot> get snapshots;

  /// `false` when not connected or the sim can't do it.
  bool tune(SimRadio radio, int khz, {required bool standby});
  bool swap(SimRadio radio);
  bool squawk(String code);

  Future<void> start();
  Future<void> stop();
}

/// X-Plane 12 through its web API, which only listens on this PC.
class XPlaneAdapter implements SimAdapter {
  XPlaneAdapter({
    this.host = '127.0.0.1',
    this.port = 8086,
    this.retryDelay = const Duration(seconds: 3),
  });

  final String host;
  final int port;
  final Duration retryDelay;

  XPlaneLiveSession? _session;
  StreamSubscription<SimSnapshot>? _subscription;
  Timer? _retry;
  bool _running = false;
  var _generation = 0;

  SimStatusMessage _status = const SimStatusMessage(state: SimState.noSim);
  final _statusChanges = StreamController<SimStatusMessage>.broadcast();
  final _snapshots = StreamController<SimSnapshot>.broadcast();

  @override
  SimKind get kind => SimKind.xplane;
  @override
  SimStatusMessage get status => _status;
  @override
  Stream<SimStatusMessage> get statusChanges => _statusChanges.stream;
  @override
  Stream<SimSnapshot> get snapshots => _snapshots.stream;
  @override
  SimSnapshot? get latest =>
      _status.state == SimState.connected ? _session?.latest : null;

  @override
  Future<void> start() async {
    if (_running) return;
    _running = true;
    unawaited(_connect(++_generation));
  }

  @override
  Future<void> stop() async {
    _running = false;
    _generation++;
    _retry?.cancel();
    await _drop();
    _set(const SimStatusMessage(state: SimState.noSim));
  }

  Future<void> _drop() async {
    await _subscription?.cancel();
    _subscription = null;
    final s = _session;
    _session = null;
    await s?.close();
  }

  Future<void> _connect(int generation) async {
    if (!_running || generation != _generation) return;
    final XPlaneLiveSession session;
    try {
      session = await XPlaneLiveSession.connect(host: host, port: port);
    } on Object catch (e) {
      if (!_running || generation != _generation) return;
      _set(
        SimStatusMessage(
          state: e is XPlaneException && e.message == 'noFlight'
              ? SimState.waitingForFlight
              : SimState.noSim,
          sim: e is XPlaneException && e.message == 'noFlight'
              ? SimKind.xplane
              : null,
        ),
      );
      _retry = Timer(retryDelay, () => _connect(generation));
      return;
    }
    if (!_running || generation != _generation) {
      await session.close();
      return;
    }
    _session = session;
    _subscription = session.snapshots.listen(_snapshots.add);
    _set(
      SimStatusMessage(
        state: SimState.connected,
        sim: SimKind.xplane,
        simVersion: session.version,
      ),
    );
    unawaited(
      session.done.then((_) async {
        if (!_running || generation != _generation || _session != session) {
          return;
        }
        await _drop();
        _set(const SimStatusMessage(state: SimState.noSim));
        _retry = Timer(retryDelay, () => _connect(generation));
      }),
    );
  }

  void _set(SimStatusMessage s) {
    if (s.state == _status.state &&
        s.sim == _status.sim &&
        s.simVersion == _status.simVersion) {
      return;
    }
    _status = s;
    if (!_statusChanges.isClosed) _statusChanges.add(s);
  }

  @override
  bool tune(SimRadio radio, int khz, {required bool standby}) =>
      _session?.tune(radio, khz, standby: standby) ?? false;
  @override
  bool swap(SimRadio radio) => _session?.swap(radio) ?? false;
  @override
  bool squawk(String code) => _session?.squawk(code) ?? false;
}
