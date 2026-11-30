import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

/// X-Plane's IFR procedures (CIFP) with the positions of the fixes they use,
/// in the shape the app's `ProcedureData.fromJson` reads.
///
/// Like X-Plane, files in `Custom Data` (e.g. Navigraph) win over
/// `Resources/default data`.
class ProcedureSource {
  ProcedureSource(this.xplaneFolder);

  final String xplaneFolder;
  Future<_Index>? _index;

  /// A data file, Custom Data first: (path, `custom` | `default`).
  (File, String)? _file(String name) {
    for (final (source, base) in [
      ('custom', p.join(xplaneFolder, 'Custom Data')),
      ('default', p.join(xplaneFolder, 'Resources', 'default data')),
    ]) {
      final f = File(p.join(base, name));
      if (f.existsSync()) return (f, source);
    }
    return null;
  }

  /// Whether [xplaneFolder] looks like an X-Plane installation with CIFP.
  bool get isValid =>
      Directory(p.join(xplaneFolder, 'Resources')).existsSync() &&
      _file('earth_fix.dat') != null;

  /// `null` when X-Plane has no procedures for [icao].
  Future<Map<String, Object?>?> procedures(String icao) async {
    final code = icao.toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{3,4}$').hasMatch(code)) return null;
    final cifpFile = _file(p.join('CIFP', '$code.dat'));
    if (cifpFile == null) return null;
    final cifp = await cifpFile.$1.readAsString(encoding: latin1);
    final index = await (_index ??= _load());

    final fixes = <String, List<double>>{};
    for (final e in _runwayPositions(cifp).entries) {
      fixes[e.key] = [e.value.$1, e.value.$2];
    }
    for (final line in const LineSplitter().convert(cifp)) {
      final colon = line.indexOf(':');
      if (colon < 0) continue;
      final kind = line.substring(0, colon);
      if (kind != 'SID' && kind != 'STAR' && kind != 'APPCH') continue;
      // seq, route type, procedure, transition, fix, region, section, sub…
      final f = line.substring(colon + 1).split(',');
      if (f.length < 8) continue;
      final ident = f[4].trim(), region = f[5].trim();
      if (ident.isEmpty || ident.startsWith('RW')) continue;
      final key = '$ident/$region';
      if (fixes.containsKey(key)) continue;
      final section = f[6].trim() + f[7].trim();
      final pos = index.position(ident, region, section, code);
      if (pos != null) fixes[key] = pos;
    }
    return {
      'airport': code,
      'airac': index.airac,
      'source': cifpFile.$2,
      'cifp': cifp,
      'fixes': fixes,
    };
  }

  Future<_Index> _load() {
    final fix = _file('earth_fix.dat')?.$1.path;
    final nav = _file('earth_nav.dat')?.$1.path;
    return Isolate.run(() => _Index.read(fix, nav));
  }

  /// `RWY:RW07C,…;N50015742,E008320467,0000;` → {'RW07C': (lat, lon)}.
  static Map<String, (double, double)> _runwayPositions(String cifp) {
    final out = <String, (double, double)>{};
    for (final line in const LineSplitter().convert(cifp)) {
      if (!line.startsWith('RWY:')) continue;
      final parts = line.split(';');
      if (parts.length < 2) continue;
      final ident = parts[0].substring(4).split(',').first.trim();
      final coords = parts[1].split(',');
      if (coords.length < 2) continue;
      final lat = dms(coords[0]), lon = dms(coords[1]);
      if (lat != null && lon != null) out[ident] = (lat, lon);
    }
    return out;
  }

  /// `N50015742` (ddmmss.ss) / `E008320467` (dddmmss.ss) → degrees.
  static double? dms(String s) {
    final m = RegExp(r'^([NSEW])(\d{2,3})(\d{2})(\d{4})$').firstMatch(s.trim());
    if (m == null) return null;
    final v =
        int.parse(m.group(2)!) +
        int.parse(m.group(3)!) / 60 +
        int.parse(m.group(4)!) / 100 / 3600;
    final r = double.parse((v).toStringAsFixed(6));
    return 'SW'.contains(m.group(1)!) ? -r : r;
  }
}

/// Fix and navaid positions by (ident, region).
class _Index {
  _Index(this.fixes, this.navaids, this.airac);

  /// `ident/region` → [(terminal area, lat, lon)].
  final Map<String, List<(String, double, double)>> fixes;

  /// `ident/region` → [(type, lat, lon)].
  final Map<String, List<(int, double, double)>> navaids;
  final String? airac;

  static _Index read(String? fixPath, String? navPath) {
    final fixes = <String, List<(String, double, double)>>{};
    final navaids = <String, List<(int, double, double)>>{};
    String? airac;
    final ws = RegExp(r'\s+');
    if (fixPath != null) {
      for (final line in File(fixPath).readAsLinesSync(encoding: latin1)) {
        airac ??= RegExp(r'data cycle (\d{4})').firstMatch(line)?.group(1);
        final f = line.trim().split(ws);
        if (f.length < 5 || f[0] == '99') continue;
        final lat = double.tryParse(f[0]), lon = double.tryParse(f[1]);
        if (lat == null || lon == null) continue;
        (fixes['${f[2]}/${f[4]}'] ??= []).add((f[3], lat, lon));
      }
    }
    if (navPath != null) {
      for (final line in File(navPath).readAsLinesSync(encoding: latin1)) {
        final f = line.trim().split(ws);
        if (f.length < 10) continue;
        final type = int.tryParse(f[0]);
        final lat = double.tryParse(f[1]), lon = double.tryParse(f[2]);
        if (type == null || type == 99 || lat == null || lon == null) {
          continue;
        }
        (navaids['${f[7]}/${f[9]}'] ??= []).add((type, lat, lon));
      }
    }
    return _Index(fixes, navaids, airac);
  }

  List<double>? position(
    String ident,
    String region,
    String section,
    String airport,
  ) {
    final key = '$ident/$region';
    final f = fixes[key] ?? const [];
    final n = navaids[key] ?? const [];
    final fix =
        f.where((x) => x.$1 == airport).firstOrNull ??
        f.where((x) => x.$1 == 'ENRT').firstOrNull ??
        f.firstOrNull;
    // VOR, NDB, DME.
    final nav = n.where((x) => const {2, 3, 12, 13}.contains(x.$1)).firstOrNull;
    final navaidFirst = section == 'D' || section == 'PN';
    final (double, double)? best = navaidFirst
        ? (nav != null
              ? (nav.$2, nav.$3)
              : fix != null
              ? (fix.$2, fix.$3)
              : null)
        : (fix != null
              ? (fix.$2, fix.$3)
              : nav != null
              ? (nav.$2, nav.$3)
              : null);
    if (best == null) return null;
    double r(double v) => double.parse(v.toStringAsFixed(6));
    return [r(best.$1), r(best.$2)];
  }
}

/// X-Plane 12 folders listed in X-Plane's own install file, existing ones
/// first.
List<String> detectXPlaneFolders({Map<String, String>? environment}) {
  final env = environment ?? Platform.environment;
  final home = env['HOME'] ?? env['USERPROFILE'] ?? '';
  final candidates = [
    if (Platform.isLinux) p.join(home, '.x-plane', 'x-plane_install_12.txt'),
    if (Platform.isMacOS)
      p.join(home, 'Library', 'Preferences', 'x-plane_install_12.txt'),
    if (Platform.isWindows && env['LOCALAPPDATA'] != null)
      p.join(env['LOCALAPPDATA']!, 'x-plane_install_12.txt'),
  ];
  final out = <String>[];
  for (final c in candidates) {
    final f = File(c);
    if (!f.existsSync()) continue;
    for (final line in f.readAsLinesSync()) {
      final dir = line.trim().replaceAll(RegExp(r'[/\\]+$'), '');
      if (dir.isNotEmpty &&
          Directory(p.join(dir, 'Resources')).existsSync() &&
          !out.contains(dir)) {
        out.add(dir);
      }
    }
  }
  return out;
}
