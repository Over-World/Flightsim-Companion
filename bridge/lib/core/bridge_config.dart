import 'dart:convert';
import 'dart:io';

import 'package:fsc_protocol/fsc_protocol.dart';
import 'package:path/path.dart' as p;

/// Settings of the bridge, stored as JSON next to the pairing data.
class BridgeConfig {
  const BridgeConfig({
    this.port = defaultBridgePort,
    this.xplanePort = 8086,
    this.xplaneFolder,
  });

  /// Port of the bridge on the LAN.
  final int port;

  /// X-Plane's web API port (Settings → Network in X-Plane).
  final int xplanePort;

  /// X-Plane 12 folder for procedures; detected when `null`.
  final String? xplaneFolder;

  BridgeConfig copyWith({int? port, int? xplanePort, String? xplaneFolder}) =>
      BridgeConfig(
        port: port ?? this.port,
        xplanePort: xplanePort ?? this.xplanePort,
        xplaneFolder: xplaneFolder ?? this.xplaneFolder,
      );

  static Future<BridgeConfig> load(File file) async {
    try {
      final j = jsonDecode(await file.readAsString());
      if (j is! Map) return const BridgeConfig();
      return BridgeConfig(
        port: j['port'] is int ? j['port'] as int : defaultBridgePort,
        xplanePort: j['xplanePort'] is int ? j['xplanePort'] as int : 8086,
        xplaneFolder: j['xplaneFolder'] as String?,
      );
    } on Object {
      return const BridgeConfig();
    }
  }

  Future<void> save(File file) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'port': port,
        'xplanePort': xplanePort,
        'xplaneFolder': ?xplaneFolder,
      }),
    );
  }
}

/// Starting the bridge with the desktop session, hidden in the tray.
class Autostart {
  Autostart({String? executable, Map<String, String>? environment})
    : _exe = executable ?? Platform.resolvedExecutable,
      _env = environment ?? Platform.environment;

  final String _exe;
  final Map<String, String> _env;
  static const _name = 'Flightsim Companion Bridge';
  static const _runKey = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';

  String get _home => _env['HOME'] ?? _env['USERPROFILE'] ?? '';

  File get _linuxFile =>
      File(p.join(_home, '.config', 'autostart', 'fsc-bridge.desktop'));
  File get _macFile => File(
    p.join(
      _home,
      'Library',
      'LaunchAgents',
      'dev.flightsimcompanion.bridge.plist',
    ),
  );

  Future<bool> get enabled async {
    if (Platform.isLinux) return _linuxFile.exists();
    if (Platform.isMacOS) return _macFile.exists();
    if (Platform.isWindows) {
      final r = await Process.run('reg', ['query', _runKey, '/v', _name]);
      return r.exitCode == 0;
    }
    return false;
  }

  Future<void> set(bool on) async {
    if (Platform.isLinux) {
      if (on) {
        await _linuxFile.parent.create(recursive: true);
        await _linuxFile.writeAsString(
          '[Desktop Entry]\nType=Application\nName=$_name\n'
          'Exec="$_exe" --hidden\nX-GNOME-Autostart-enabled=true\n',
        );
      } else if (await _linuxFile.exists()) {
        await _linuxFile.delete();
      }
    } else if (Platform.isMacOS) {
      if (on) {
        await _macFile.parent.create(recursive: true);
        await _macFile.writeAsString(
          '<?xml version="1.0" encoding="UTF-8"?>\n'
          '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" '
          '"http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n'
          '<plist version="1.0"><dict>'
          '<key>Label</key><string>dev.flightsimcompanion.bridge</string>'
          '<key>ProgramArguments</key><array><string>$_exe</string>'
          '<string>--hidden</string></array>'
          '<key>RunAtLoad</key><true/></dict></plist>\n',
        );
      } else if (await _macFile.exists()) {
        await _macFile.delete();
      }
    } else if (Platform.isWindows) {
      await Process.run(
        'reg',
        on
            ? ['add', _runKey, '/v', _name, '/d', '"$_exe" --hidden', '/f']
            : ['delete', _runKey, '/v', _name, '/f'],
      );
    }
  }
}
