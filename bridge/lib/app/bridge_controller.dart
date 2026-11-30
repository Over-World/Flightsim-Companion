import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:path/path.dart' as p;

import '../core/bridge_config.dart';
import '../core/bridge_server.dart';
import '../core/pairing.dart';
import '../core/procedure_source.dart';
import '../core/sim_adapter.dart';

const bridgeVersion = '0.1.0';

/// Everything the bridge window shows and changes.
class BridgeController extends ChangeNotifier {
  BridgeController._(this._dir, this.config, this.pairing, this.autostart);

  /// Loads settings and pairings from [directory] and starts serving.
  static Future<BridgeController> start(Directory directory) async {
    final config = await BridgeConfig.load(
      File(p.join(directory.path, 'config.json')),
    );
    final pairing = PairingStore(File(p.join(directory.path, 'pairing.json')));
    await pairing.load();
    final c = BridgeController._(directory, config, pairing, Autostart());
    await c._start();
    return c;
  }

  final Directory _dir;
  BridgeConfig config;
  final PairingStore pairing;
  final Autostart autostart;

  late XPlaneAdapter _sim;
  BridgeServer? _server;
  BonsoirBroadcast? _broadcast;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// The port is taken (another bridge running?).
  String? serverError;

  /// Advertising on the LAN failed (e.g. no avahi on Linux).
  bool discoveryFailed = false;
  bool autostartEnabled = false;

  /// IPv4 addresses on the LAN, best first.
  List<String> addresses = const [];

  String get name => Platform.localHostname;
  SimStatusMessage get simStatus => _sim.status;
  List<ConnectedClient> get clients => _server?.clients ?? const [];

  /// The X-Plane folder in use: the configured one or the detected one.
  String? get xplaneFolder =>
      config.xplaneFolder ?? detectXPlaneFolders().firstOrNull;

  ProcedureSource? _procedures;
  ProcedureSource? get procedures {
    final folder = xplaneFolder;
    if (folder == null) return null;
    if (_procedures?.xplaneFolder != folder) {
      _procedures = ProcedureSource(folder);
    }
    return _procedures;
  }

  PairingInfo pairingInfo(String address) => PairingInfo(
    host: address,
    port: _server?.port ?? config.port,
    code: pairing.code,
    name: name,
  );

  Future<void> _start() async {
    autostartEnabled = await autostart.enabled;
    addresses = await lanAddresses();
    _sim = XPlaneAdapter(port: config.xplanePort);
    _subscriptions
      ..add(_sim.statusChanges.listen((_) => notifyListeners()))
      ..add(pairing.changes.listen((_) => notifyListeners()));
    await _sim.start();
    await _serve();
  }

  Future<void> _serve() async {
    final server = BridgeServer(
      sim: _sim,
      pairing: pairing,
      name: name,
      version: bridgeVersion,
      procedures: () => procedures,
    );
    try {
      await server.start(port: config.port);
      serverError = null;
      _server = server;
      _subscriptions.add(server.clientChanges.listen((_) => notifyListeners()));
      await _advertise();
    } on SocketException catch (e) {
      serverError = e.osError?.message ?? e.message;
    }
    notifyListeners();
  }

  Future<void> _advertise() async {
    await _broadcast?.stop();
    try {
      final b = BonsoirBroadcast(
        service: BonsoirService(
          name: 'Flightsim Companion Bridge on $name',
          type: bridgeServiceType,
          port: config.port,
          attributes: {'protocol': '$protocolVersion', 'name': name},
        ),
      );
      await b.initialize();
      await b.start();
      _broadcast = b;
      discoveryFailed = false;
    } on Object {
      discoveryFailed = true;
    }
  }

  Future<void> _saveConfig() =>
      config.save(File(p.join(_dir.path, 'config.json')));

  Future<void> setXPlaneFolder(String folder) async {
    config = config.copyWith(xplaneFolder: folder);
    await _saveConfig();
    notifyListeners();
  }

  /// Applies new ports: restarts the server and the X-Plane connection.
  Future<void> setPorts({required int port, required int xplanePort}) async {
    if (port == config.port && xplanePort == config.xplanePort) return;
    final simChanged = xplanePort != config.xplanePort;
    config = config.copyWith(port: port, xplanePort: xplanePort);
    await _saveConfig();
    await _server?.dispose();
    _server = null;
    if (simChanged) {
      await _sim.stop();
      _sim = XPlaneAdapter(port: xplanePort);
      _subscriptions.add(_sim.statusChanges.listen((_) => notifyListeners()));
      await _sim.start();
    }
    await _serve();
  }

  Future<void> setAutostart(bool on) async {
    await autostart.set(on);
    autostartEnabled = await autostart.enabled;
    notifyListeners();
  }

  Future<void> revoke(String id) => pairing.revoke(id);
  void newCode() => pairing.newCode();

  Future<void> refreshAddresses() async {
    addresses = await lanAddresses();
    notifyListeners();
  }

  Future<void> shutdown() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _broadcast?.stop();
    await _server?.dispose();
    await _sim.stop();
  }
}

/// LAN IPv4 addresses, private home-network ranges first; virtual
/// interfaces (Docker, VMs, VPNs) last.
Future<List<String>> lanAddresses() async {
  final List<NetworkInterface> interfaces;
  try {
    interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
  } on Object {
    return const [];
  }
  int rank(NetworkInterface i, InternetAddress a) {
    final virtual = RegExp(
      r'^(docker|br-|veth|virbr|vmnet|vbox|tun|tap|tailscale|wg|zt)',
      caseSensitive: false,
    ).hasMatch(i.name);
    final ip = a.address;
    final private =
        ip.startsWith('192.168.') ||
        ip.startsWith('10.') ||
        RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(ip);
    return (virtual ? 2 : 0) + (private ? 0 : 1);
  }

  final all = [
    for (final i in interfaces)
      for (final a in i.addresses)
        if (!a.isLoopback && !a.isLinkLocal) (rank(i, a), a.address),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, ip) in all) ip];
}
