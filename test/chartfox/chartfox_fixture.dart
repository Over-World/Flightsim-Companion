import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flightsim_companion/core/service_credentials.dart';
import 'package:http/http.dart' as http;

final chartFoxClient = OAuthClient(
  clientId: 'test-client',
  authorizeUrl: Uri.parse('https://api.chartfox.org/oauth/authorize'),
  tokenUrl: Uri.parse('https://api.chartfox.org/oauth/token'),
  apiUrl: Uri.parse('https://api.chartfox.org'),
);

/// A made-up ChartFox: code `good-code` (with the right PKCE verifier) and
/// refresh token `refresh-1` give access token `access-1`; EDFE has three
/// charts, one only as a website link.
class FakeChartFox {
  final requests = <http.BaseRequest>[];
  String? expectedChallenge;
  bool refreshAllowed = true;
  int tokenCount = 0;

  /// Answers ChartFox requests, `null` for anything else.
  http.Response? handle(http.Request r) {
    final host = r.url.host;
    if (host != 'api.chartfox.org' && host != 'files.chartfox.org') {
      return null;
    }
    requests.add(r);
    final path = r.url.path;
    if (path == '/oauth/token') {
      final f = Uri.splitQueryString(r.body);
      if (f['client_id'] != 'test-client') {
        return _json({'error': 'invalid_client'}, 401);
      }
      final ok = switch (f['grant_type']) {
        'authorization_code' =>
          f['code'] == 'good-code' &&
              f['redirect_uri'] == 'dev.flightsimcompanion:/oauth/chartfox' &&
              base64Url
                      .encode(
                        sha256
                            .convert(ascii.encode(f['code_verifier'] ?? ''))
                            .bytes,
                      )
                      .replaceAll('=', '') ==
                  expectedChallenge,
        'refresh_token' => refreshAllowed && f['refresh_token'] == 'refresh-1',
        _ => false,
      };
      if (!ok) return _json({'error': 'invalid_grant'}, 400);
      tokenCount++;
      return _json({
        'token_type': 'Bearer',
        'access_token': 'access-$tokenCount',
        'refresh_token': 'refresh-1',
        'expires_in': 3600,
      }, 200);
    }
    if (host == 'files.chartfox.org') {
      // Signed file URLs; our token must not go there.
      if (r.headers.containsKey('Authorization')) return _json({}, 400);
      return http.Response.bytes(
        utf8.encode('%PDF-1.4 fake'),
        200,
        headers: {'content-type': 'application/pdf'},
      );
    }
    if (!(r.headers['Authorization'] ?? '').startsWith('Bearer access-')) {
      return _json({'message': 'Unauthenticated.'}, 401);
    }
    if (path == '/v2/user') {
      return _json({
        'data': {'name': 'Test Pilot'},
      }, 200);
    }
    if (path == '/v2/airports/EDFE/charts') {
      return _json({
        'data': [
          {
            'id': 'cf-1',
            'name': 'Aerodrome Chart',
            'code': 'AD 2 EDFE 2-1',
            'type': 3,
          },
          {'id': 'cf-2', 'name': 'VFR Approach Chart', 'type': 1},
          {'id': 'cf-3', 'name': 'NOTAM page', 'type': 2},
        ],
      }, 200);
    }
    if (path.startsWith('/v2/airports/')) {
      return _json({'message': 'Airport not found'}, 404);
    }
    if (path == '/v2/charts/cf-1' || path == '/v2/charts/cf-2') {
      return _json({
        'data': {
          'id': path.split('/').last,
          'files': [
            {'type': 1, 'url': 'https://files.chartfox.org/x.png'},
            {'type': 0, 'url': 'https://files.chartfox.org/x.pdf?sig=1'},
          ],
        },
      }, 200);
    }
    if (path == '/v2/charts/cf-3') {
      return _json({
        'data': {
          'id': 'cf-3',
          'files': [],
          'source_url_type': 2,
          'source_url': 'https://aip.example/notam.html',
        },
      }, 200);
    }
    if (path == '/v2/charts/cf-4') {
      return _json({
        'data': {'id': 'cf-4', 'files': [], 'source_url_type': 2},
      }, 200);
    }
    return _json({'message': 'Not found'}, 404);
  }

  /// What the browser tab returns after the user logs in: echoes `state`,
  /// remembers the PKCE challenge.
  Future<String> login(Uri url, String scheme) async {
    final q = url.queryParameters;
    expectedChallenge = q['code_challenge'];
    return '$scheme:/oauth/chartfox?code=good-code&state=${q['state']}';
  }

  static http.Response _json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}
