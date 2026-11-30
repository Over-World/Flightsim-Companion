import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../db/database.dart';
import '../repositories/charts_repository.dart';
import 'chartfox_auth.dart';

/// ChartFox's chart types (API enum).
enum ChartFoxType {
  unknown(0),
  general(1),
  textual(2),
  groundLayout(3),
  sid(4),
  star(5),
  approach(6),
  transition(7),
  briefing(99);

  const ChartFoxType(this.code);
  final int code;

  static ChartFoxType of(Object? v) => switch (v) {
    final num n => values.where((t) => t.code == n).firstOrNull ?? unknown,
    final String s =>
      values
              .where((t) => t.name.toLowerCase() == s.toLowerCase())
              .firstOrNull ??
          (int.tryParse(s) == null ? unknown : of(int.parse(s))),
    _ => unknown,
  };

  ChartCategory get category => switch (this) {
    general || textual || briefing => ChartCategory.airport,
    groundLayout => ChartCategory.ground,
    sid => ChartCategory.departure,
    star => ChartCategory.arrival,
    approach || transition => ChartCategory.approach,
    unknown => ChartCategory.other,
  };
}

/// One chart in ChartFox's index of an airport.
class ChartFoxChart {
  const ChartFoxChart({
    required this.id,
    required this.airport,
    required this.name,
    required this.type,
    this.code,
  });

  final String id;
  final String airport;
  final String name;
  final ChartFoxType type;

  /// The chart's own number, e.g. `AD 2 EDDF 4-2-1`.
  final String? code;

  /// [Charts.source] of the cached copy.
  String get source => 'chartfox:$id';

  static ChartFoxChart? fromJson(Object? j, String airport) {
    if (j is! Map) return null;
    final id = j['id'];
    final name = j['name'];
    if (id == null || name is! String) return null;
    final code = j['code'];
    return ChartFoxChart(
      id: '$id',
      airport: airport,
      name: name.trim(),
      type: ChartFoxType.of(j['type']),
      code: code is String && code.trim().isNotEmpty ? code.trim() : null,
    );
  }
}

enum ChartFoxError {
  /// Not logged in, or ChartFox no longer accepts the login.
  notLoggedIn,

  /// ChartFox doesn't know the airport.
  notFound,

  /// The chart is only a link to a website, no file, and ChartFox didn't
  /// send the link (older login without `charts:view_source_url`).
  noFile,
  offline,
  failed,
}

/// The chart is a web page at [url] (the publisher's site), not a file:
/// open it in a browser tab.
class ChartFoxLink implements Exception {
  const ChartFoxLink(this.url);
  final Uri url;

  @override
  String toString() => 'ChartFoxLink($url)';
}

class ChartFoxException implements Exception {
  const ChartFoxException(this.error);
  final ChartFoxError error;

  @override
  String toString() => 'ChartFoxException(${error.name})';
}

/// ChartFox charts: the index per airport (cached for [indexLifetime]) and
/// chart files cached as charts of the app with source `chartfox:<id>`, so
/// the viewer, night mode and ink work as for imported charts. Cached
/// files are renewed after [fileLifetime] (one AIRAC cycle).
///
/// ChartFox's API terms ask for caching to keep API calls down and forbid
/// passing the data on: cached charts can't be edited or exported.
class ChartFoxRepository {
  ChartFoxRepository(
    this._db,
    this._auth,
    this._charts, {
    http.Client? client,
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _now = clock ?? DateTime.now;

  static const indexLifetime = Duration(days: 7);
  static const fileLifetime = Duration(days: 28);

  final AppDatabase _db;
  final ChartFoxAuth _auth;
  final ChartsRepository _charts;
  final http.Client _client;
  final DateTime Function() _now;

  Future<http.Response> _get(Uri url, {bool auth = true}) async {
    final token = auth ? await _auth.accessToken() : null;
    if (auth && token == null) {
      // Still logged in: the token couldn't be refreshed for lack of
      // network.
      throw ChartFoxException(
        _auth.isLoggedIn ? ChartFoxError.offline : ChartFoxError.notLoggedIn,
      );
    }
    try {
      final r = await _client
          .get(
            url,
            headers: {
              'Accept': 'application/json',
              'Authorization': ?(token == null ? null : 'Bearer $token'),
            },
          )
          .timeout(const Duration(seconds: 30));
      if (r.statusCode == 401) {
        throw const ChartFoxException(ChartFoxError.notLoggedIn);
      }
      return r;
    } on Object catch (e) {
      if (e is http.ClientException || e is TimeoutException) {
        throw const ChartFoxException(ChartFoxError.offline);
      }
      rethrow;
    }
  }

  Uri _api(String path) {
    final base = _auth.apiUrl;
    if (base == null) throw const ChartFoxException(ChartFoxError.notLoggedIn);
    return base.resolve(path);
  }

  /// The charts of [airport]; from the cache unless it is old or [refresh].
  /// Falls back to the cache when ChartFox can't be reached.
  Future<List<ChartFoxChart>> list(
    String airport, {
    bool refresh = false,
  }) async {
    final icao = airport.toUpperCase();
    final cached = await (_db.select(
      _db.chartFoxIndex,
    )..where((c) => c.airportIdent.equals(icao))).getSingleOrNull();
    final fresh =
        cached != null && _now().difference(cached.fetchedAt) < indexLifetime;
    if (cached != null && fresh && !refresh) return _parse(cached.data, icao);
    final http.Response r;
    try {
      r = await _get(_api('/v2/airports/$icao/charts'));
    } on ChartFoxException catch (e) {
      if (cached != null && e.error == ChartFoxError.offline) {
        return _parse(cached.data, icao);
      }
      rethrow;
    }
    if (r.statusCode == 404) {
      throw const ChartFoxException(ChartFoxError.notFound);
    }
    if (r.statusCode != 200) {
      if (cached != null) return _parse(cached.data, icao);
      throw const ChartFoxException(ChartFoxError.failed);
    }
    final body = utf8.decode(r.bodyBytes);
    final charts = _parse(body, icao);
    await _db
        .into(_db.chartFoxIndex)
        .insertOnConflictUpdate(
          ChartFoxIndexCompanion.insert(
            airportIdent: icao,
            data: body,
            fetchedAt: _now(),
          ),
        );
    return charts;
  }

  /// The API answers `{data: [...]}`; a bare list is accepted too.
  static List<ChartFoxChart> _parse(String body, String icao) {
    final Object? j;
    try {
      j = jsonDecode(body);
    } on FormatException {
      return const [];
    }
    final items = switch (j) {
      final List l => l,
      {'data': final List l} => l,
      _ => const [],
    };
    return [for (final i in items) ?ChartFoxChart.fromJson(i, icao)]
      ..sort((a, b) {
        final c = a.type.category.index.compareTo(b.type.category.index);
        return c != 0 ? c : a.name.compareTo(b.name);
      });
  }

  /// Already cached charts of these airports, by ChartFox id.
  Stream<Map<String, Chart>> watchCached(Iterable<String> airports) => _charts
      .watchForAirports(airports)
      .map(
        (list) => {
          for (final c in list)
            if (c.source.startsWith('chartfox:'))
              c.source.substring('chartfox:'.length): c,
        },
      );

  /// The app chart for [chart], downloaded if needed; returns its id.
  /// Throws [ChartFoxLink] for charts that are only a web page.
  /// A cached copy is renewed after [fileLifetime] when ChartFox answers,
  /// and used as it is offline.
  Future<int> open(ChartFoxChart chart) async {
    final cached = await _charts.bySource(chart.source);
    if (cached != null && _now().difference(cached.createdAt) < fileLifetime) {
      return cached.id;
    }
    final (String fileName, Stream<List<int>> content) download;
    try {
      download = await _download(chart);
    } on ChartFoxException catch (e) {
      if (cached != null && e.error == ChartFoxError.offline) {
        return cached.id;
      }
      rethrow;
    }
    if (cached != null) {
      await _charts.replaceContent(cached, download.$1, download.$2);
      return cached.id;
    }
    return _charts.import(
      download.$1,
      download.$2,
      airportIdent: chart.airport,
      name: chart.name,
      category: chart.type.category,
      source: chart.source,
    );
  }

  Future<(String, Stream<List<int>>)> _download(ChartFoxChart chart) async {
    final r = await _get(_api('/v2/charts/${Uri.encodeComponent(chart.id)}'));
    if (r.statusCode == 404) {
      throw const ChartFoxException(ChartFoxError.notFound);
    }
    if (r.statusCode != 200) {
      throw const ChartFoxException(ChartFoxError.failed);
    }
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    final data = j is Map && j['data'] is Map ? j['data'] as Map : j;
    if (data is! Map) throw const ChartFoxException(ChartFoxError.failed);
    // Files: type 0 = PDF, 1 = image. PDF first.
    final files = [
      if (data['files'] case final List l)
        for (final f in l)
          if (f is Map &&
              f['url'] is String &&
              (f['type'] == 0 || f['type'] == 1))
            (type: f['type'] as int, url: f['url'] as String),
    ]..sort((a, b) => a.type.compareTo(b.type));
    final file = files.firstOrNull;
    if (file == null) {
      final source = Uri.tryParse('${data['source_url'] ?? ''}');
      if (source != null &&
          (source.scheme == 'https' || source.scheme == 'http')) {
        throw ChartFoxLink(source);
      }
      throw const ChartFoxException(ChartFoxError.noFile);
    }

    final url = Uri.parse(file.url);
    // Our token only goes to ChartFox itself, not to a file host.
    final api = _auth.apiUrl!;
    final r2 = await _get(url, auth: url.host == api.host);
    if (r2.statusCode != 200) {
      throw const ChartFoxException(ChartFoxError.failed);
    }
    final contentType = r2.headers['content-type'] ?? '';
    final ext = file.type == 0 || contentType.contains('pdf')
        ? '.pdf'
        : contentType.contains('jpeg')
        ? '.jpg'
        : '.png';
    return ('${chart.id}$ext', Stream<List<int>>.value(r2.bodyBytes));
  }
}
