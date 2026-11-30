import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// External services that need app-owned credentials or configuration.
enum AppService { openAip, chartFox }

/// Where and how to reach a service.
class ServiceEndpoint {
  const ServiceEndpoint({required this.baseUri, this.headers = const {}});

  final Uri baseUri;
  final Map<String, String> headers;
}

/// OAuth settings of a service the user logs into (public client, PKCE).
class OAuthClient {
  const OAuthClient({
    required this.clientId,
    required this.authorizeUrl,
    required this.tokenUrl,
    required this.apiUrl,
  });

  final String clientId;
  final Uri authorizeUrl;
  final Uri tokenUrl;
  final Uri apiUrl;
}

/// Single access point for service configuration. Users never enter keys.
/// Public values (e.g. an OAuth client id for PKCE) are built in; secret
/// app-owned keys never are: they stay on the key service (`server/keys`),
/// which proxies those calls.
abstract interface class ServiceCredentials implements Listenable {
  /// `null` when the service is not available: the feature must then be
  /// disabled with a hint.
  OAuthClient? oauthClient(AppService service);

  bool isAvailable(AppService service);
}

/// The ChartFox OAuth client: public (PKCE, no secret), so it is built in.
final builtInChartFoxClient = OAuthClient(
  clientId: '01a22cad-4adb-73c4-975d-bfcbfa3b29ba',
  authorizeUrl: Uri.parse('https://api.chartfox.org/oauth/authorize'),
  tokenUrl: Uri.parse('https://api.chartfox.org/oauth/token'),
  apiUrl: Uri.parse('https://api.chartfox.org'),
);

/// Built-in public configuration, updated from the key service's
/// `/v1/config` when it answers (e.g. a rotated client id); the last
/// answer is kept for offline starts.
class RemoteServiceConfig extends ChangeNotifier implements ServiceCredentials {
  RemoteServiceConfig(this._prefs, {http.Client? client, Uri? baseUri})
    : _client = client ?? http.Client(),
      baseUri = baseUri ?? defaultBaseUri {
    _apply(_prefs.getString(_prefsKey));
  }

  /// `--dart-define=FSC_API_URL=http://192.168.1.20:8080` for development.
  static final defaultBaseUri = Uri.parse(
    const String.fromEnvironment(
      'FSC_API_URL',
      defaultValue: 'https://fsc-api.over-world.org',
    ),
  );
  static const _prefsKey = 'serviceConfig';

  final SharedPreferences _prefs;
  final http.Client _client;
  final Uri baseUri;
  OAuthClient? _chartFox = builtInChartFoxClient;
  bool _openAip = false;

  @override
  OAuthClient? oauthClient(AppService service) => switch (service) {
    AppService.chartFox => _chartFox,
    AppService.openAip => null,
  };

  @override
  bool isAvailable(AppService service) => switch (service) {
    AppService.chartFox => _chartFox != null,
    AppService.openAip => _openAip,
  };

  /// Fetches the current configuration; keeps the stored one when the key
  /// service can't be reached.
  Future<void> refresh() async {
    try {
      final r = await _client
          .get(baseUri.resolve('/v1/config'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final text = utf8.decode(r.bodyBytes);
      if (!_apply(text)) return;
      await _prefs.setString(_prefsKey, text);
      notifyListeners();
    } on Object catch (e) {
      if (e is! http.ClientException && e is! TimeoutException) rethrow;
    }
  }

  bool _apply(String? text) {
    if (text == null) return false;
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return false;
    }
    if (json is! Map) return false;
    final cf = json['chartfox'];
    // Without a client from the service the built-in one stays.
    _chartFox = cf is Map && cf['clientId'] is String
        ? OAuthClient(
            clientId: cf['clientId'] as String,
            authorizeUrl: Uri.parse(
              cf['authorizeUrl'] as String? ??
                  'https://api.chartfox.org/oauth/authorize',
            ),
            tokenUrl: Uri.parse(
              cf['tokenUrl'] as String? ??
                  'https://api.chartfox.org/oauth/token',
            ),
            apiUrl: Uri.parse(
              cf['apiUrl'] as String? ?? 'https://api.chartfox.org',
            ),
          )
        : builtInChartFoxClient;
    final oa = json['openaip'];
    _openAip = oa is Map && oa['available'] == true;
    return true;
  }
}

/// Fixed configuration, for tests.
class StaticServiceCredentials extends ChangeNotifier
    implements ServiceCredentials {
  StaticServiceCredentials({this.chartFox});

  final OAuthClient? chartFox;

  @override
  OAuthClient? oauthClient(AppService service) =>
      service == AppService.chartFox ? chartFox : null;

  @override
  bool isAvailable(AppService service) => oauthClient(service) != null;
}
