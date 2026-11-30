import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:http/http.dart' as http;

import '../../core/cifp.dart';
import '../db/database.dart';

/// An airport's procedures as served by `tool/procedure_server.py`.
class ProcedureData {
  ProcedureData({
    required this.airport,
    required this.cifp,
    required this.positions,
    required this.fetchedAt,
    this.airac,
    this.source,
  });

  /// [json] as the server sends it.
  factory ProcedureData.fromJson(
    Map<String, dynamic> json, {
    required DateTime fetchedAt,
  }) {
    final fixes = json['fixes'];
    return ProcedureData(
      airport: json['airport'] as String? ?? '',
      cifp: json['cifp'] as String? ?? '',
      airac: json['airac'] as String?,
      source: json['source'] as String?,
      fetchedAt: fetchedAt,
      positions: {
        if (fixes is Map)
          for (final e in fixes.entries)
            if (e.value case [final num lat, final num lon])
              '${e.key}': (lat.toDouble(), lon.toDouble()),
      },
    );
  }

  final String airport;
  final String cifp;

  /// `DF967/ED` or `RW25L` → (lat, lon).
  final Map<String, (double, double)> positions;
  final String? airac;

  /// `default` or `custom` (X-Plane's Custom Data, e.g. Navigraph).
  final String? source;
  final DateTime fetchedAt;

  late final AirportProcedures procedures = AirportProcedures.parse(cifp);

  (double, double)? position(ProcedureLeg leg) =>
      leg.fix.isEmpty ? null : positions[leg.key];

  String encode() => jsonEncode({
    'airport': airport,
    'cifp': cifp,
    'airac': airac,
    'source': source,
    'fixes': {
      for (final e in positions.entries) e.key: [e.value.$1, e.value.$2],
    },
  });
}

/// Why procedures can't be loaded.
enum ProcedureError {
  /// No X-Plane PC set in the settings.
  noHost,

  /// The procedure server doesn't answer.
  unreachable,

  /// X-Plane has no procedures for this airport.
  notFound,
}

class ProcedureException implements Exception {
  const ProcedureException(this.error);
  final ProcedureError error;

  @override
  String toString() => 'ProcedureException(${error.name})';
}

/// Procedures per airport: from the cache, or from the procedure server on
/// the X-Plane PC (then cached for offline use).
class ProcedureRepository {
  ProcedureRepository(this._db, {http.Client? client})
    : _client = client ?? http.Client();

  final AppDatabase _db;
  final http.Client _client;

  /// Cached data, unless [refresh]; else from `http://host:port`. Falls back
  /// to the cache when the server can't be reached.
  Future<ProcedureData> load(
    String airport, {
    required String host,
    required int port,
    bool refresh = false,
  }) async {
    final icao = airport.toUpperCase();
    final cached = await _cached(icao);
    if (cached != null && !refresh) return cached;
    if (host.isEmpty) {
      if (cached != null) return cached;
      throw const ProcedureException(ProcedureError.noHost);
    }
    final http.Response response;
    try {
      response = await _client
          .get(
            Uri(
              scheme: 'http',
              host: host,
              port: port,
              path: '/procedures/$icao',
            ),
          )
          .timeout(const Duration(seconds: 10));
    } on Object catch (e) {
      if (e is! http.ClientException && e is! TimeoutException) rethrow;
      if (cached != null) return cached;
      throw const ProcedureException(ProcedureError.unreachable);
    }
    if (response.statusCode == 404) {
      throw const ProcedureException(ProcedureError.notFound);
    }
    final Object? json;
    try {
      json = response.statusCode == 200
          ? jsonDecode(utf8.decode(response.bodyBytes))
          : null;
    } on FormatException {
      throw const ProcedureException(ProcedureError.unreachable);
    }
    if (json is! Map<String, dynamic>) {
      if (cached != null) return cached;
      throw const ProcedureException(ProcedureError.unreachable);
    }
    final data = ProcedureData.fromJson(json, fetchedAt: DateTime.now());
    await _db
        .into(_db.procedureCache)
        .insertOnConflictUpdate(
          ProcedureCacheCompanion.insert(
            airportIdent: icao,
            data: data.encode(),
            fetchedAt: data.fetchedAt,
          ),
        );
    return data;
  }

  Future<ProcedureData?> _cached(String icao) async {
    final row = await (_db.select(
      _db.procedureCache,
    )..where((c) => c.airportIdent.equals(icao))).getSingleOrNull();
    if (row == null) return null;
    final Object? json;
    try {
      json = jsonDecode(row.data);
    } on FormatException {
      return null;
    }
    return json is Map<String, dynamic>
        ? ProcedureData.fromJson(json, fetchedAt: row.fetchedAt)
        : null;
  }
}

/// Route waypoints for [procedure]: legs with a known position, without the
/// missed approach and runway points. [tasKt] and [fuelFlowLph] go on every
/// leg (e.g. the OFP's approach values); a speed limit lowers the TAS.
List<FlightWaypointsCompanion> procedureWaypoints(
  ProcedureData data,
  Procedure procedure, {
  String? runway,
  String? transition,
  int? tasKt,
  double? fuelFlowLph,
}) {
  final out = <FlightWaypointsCompanion>[];
  for (final leg in procedure.legs(runway: runway, transition: transition)) {
    if (leg.missedApproach || leg.fix.isEmpty || leg.fix.startsWith('RW')) {
      continue;
    }
    final pos = data.position(leg);
    if (pos == null) continue;
    if (out.isNotEmpty && out.last.ident.value == leg.fix) continue;
    final limit = leg.speedLimitKt;
    out.add(
      FlightWaypointsCompanion.insert(
        flightId: 0,
        sequence: 0,
        kind: WaypointKind.fix,
        ident: leg.fix,
        latitude: pos.$1,
        longitude: pos.$2,
        altitudeFt: Value(leg.planningAltitudeFt),
        via: Value(procedure.ident),
        notes: Value(
          [
            ?leg.altitudeText,
            ?leg.speedText,
            if (leg.role.isNotEmpty) leg.role,
          ].join(' · '),
        ),
        tasKt: Value(
          limit != null && (tasKt == null || limit < tasKt) ? limit : tasKt,
        ),
        fuelFlowLph: Value(fuelFlowLph),
      ),
    );
  }
  return out;
}
