import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;

import '../../core/service_credentials.dart';

/// A user's ChartFox tokens.
class ChartFoxTokens {
  const ChartFoxTokens({
    required this.access,
    required this.expiresAt,
    this.refresh,
    this.userName,
  });

  final String access;
  final String? refresh;
  final DateTime expiresAt;
  final String? userName;

  ChartFoxTokens withName(String? name) => ChartFoxTokens(
    access: access,
    refresh: refresh,
    expiresAt: expiresAt,
    userName: name,
  );

  String encode() => jsonEncode({
    'access': access,
    'refresh': ?refresh,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'userName': ?userName,
  });

  static ChartFoxTokens? decode(String? text) {
    if (text == null) return null;
    try {
      final j = jsonDecode(text);
      if (j is! Map || j['access'] is! String) return null;
      return ChartFoxTokens(
        access: j['access'] as String,
        refresh: j['refresh'] as String?,
        expiresAt:
            DateTime.tryParse('${j['expiresAt']}') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        userName: j['userName'] as String?,
      );
    } on FormatException {
      return null;
    }
  }
}

/// Where the tokens live: Android Keystore, or memory in tests.
abstract interface class ChartFoxTokenStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureChartFoxTokenStore implements ChartFoxTokenStore {
  const SecureChartFoxTokenStore();

  static const _key = 'chartfoxTokens';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}

class MemoryChartFoxTokenStore implements ChartFoxTokenStore {
  String? value;

  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
  @override
  Future<void> delete() async => value = null;
}

/// Opens [url] in a browser tab and returns the URL ChartFox redirects to.
typedef WebAuthenticate = Future<String> Function(
  Uri url,
  String callbackScheme,
);

Future<String> _flutterWebAuth(Uri url, String scheme) =>
    FlutterWebAuth2.authenticate(
      url: url.toString(),
      callbackUrlScheme: scheme,
    );

enum ChartFoxAuthError {
  /// The user closed the login.
  cancelled,

  /// ChartFox refused or answered something unexpected.
  failed,

  /// No network.
  offline,

  /// The key service didn't provide a ChartFox client.
  unavailable,
}

class ChartFoxAuthException implements Exception {
  const ChartFoxAuthException(this.error);
  final ChartFoxAuthError error;

  @override
  String toString() => 'ChartFoxAuthException(${error.name})';
}

/// The user's ChartFox login: OAuth 2.0 authorization code with PKCE, a
/// public client (no secret), tokens refreshed when they run out.
class ChartFoxAuth extends ChangeNotifier {
  ChartFoxAuth({
    required this.config,
    this.store = const SecureChartFoxTokenStore(),
    http.Client? client,
    WebAuthenticate? authenticate,
    DateTime Function()? clock,
    Random? random,
  }) : _client = client ?? http.Client(),
       _authenticate = authenticate ?? _flutterWebAuth,
       _now = clock ?? DateTime.now,
       _random = random ?? Random.secure() {
    config.addListener(notifyListeners);
  }

  static const callbackScheme = 'dev.flightsimcompanion';
  static const redirectUri = '$callbackScheme:/oauth/chartfox';
  static const scopes =
      'oauth:user:name airports:view charts:index charts:view charts:files '
      'charts:view_source_url';

  final ServiceCredentials config;
  final ChartFoxTokenStore store;
  final http.Client _client;
  final WebAuthenticate _authenticate;
  final DateTime Function() _now;
  final Random _random;

  ChartFoxTokens? _tokens;
  Future<ChartFoxTokens?>? _refreshing;
  bool _loaded = false;

  OAuthClient? get _oauth => config.oauthClient(AppService.chartFox);

  /// The key service provides a ChartFox client.
  bool get isAvailable => _oauth != null;
  bool get isLoggedIn => _tokens != null;
  String? get userName => _tokens?.userName;
  Uri? get apiUrl => _oauth?.apiUrl;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    _tokens = ChartFoxTokens.decode(await store.read());
    notifyListeners();
  }

  String _randomString(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    return List.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  static String challengeFor(String verifier) => base64Url
      .encode(sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');

  Future<void> login() async {
    final oauth = _oauth;
    if (oauth == null) {
      throw const ChartFoxAuthException(ChartFoxAuthError.unavailable);
    }
    final verifier = _randomString(64);
    final state = _randomString(24);
    final url = oauth.authorizeUrl.replace(
      queryParameters: {
        'response_type': 'code',
        'client_id': oauth.clientId,
        'redirect_uri': redirectUri,
        'scope': scopes,
        'state': state,
        'code_challenge': challengeFor(verifier),
        'code_challenge_method': 'S256',
      },
    );
    final String result;
    try {
      result = await _authenticate(url, callbackScheme);
    } on Exception catch (e) {
      // flutter_web_auth_2 reports a closed tab as CANCELED.
      throw ChartFoxAuthException(
        '$e'.contains('CANCELED')
            ? ChartFoxAuthError.cancelled
            : ChartFoxAuthError.failed,
      );
    }
    final q = Uri.parse(result).queryParameters;
    if (q['state'] != state || q['code'] == null) {
      throw ChartFoxAuthException(
        q['error'] == 'access_denied'
            ? ChartFoxAuthError.cancelled
            : ChartFoxAuthError.failed,
      );
    }
    var tokens = await _token(oauth, {
      'grant_type': 'authorization_code',
      'client_id': oauth.clientId,
      'redirect_uri': redirectUri,
      'code': q['code']!,
      'code_verifier': verifier,
    });
    if (tokens == null) {
      throw const ChartFoxAuthException(ChartFoxAuthError.failed);
    }
    tokens = tokens.withName(await _userName(oauth, tokens.access));
    await _save(tokens);
  }

  /// A valid access token, refreshed if needed; `null` when logged out
  /// (also after ChartFox refused the refresh).
  Future<String?> accessToken() async {
    await load();
    final t = _tokens;
    if (t == null) return null;
    if (_now().isBefore(t.expiresAt.subtract(const Duration(minutes: 1)))) {
      return t.access;
    }
    final fresh = await (_refreshing ??= _refresh(t)
        .whenComplete(() => _refreshing = null));
    return fresh?.access;
  }

  Future<ChartFoxTokens?> _refresh(ChartFoxTokens t) async {
    final oauth = _oauth;
    if (oauth == null || t.refresh == null) {
      await logout();
      return null;
    }
    final ChartFoxTokens? fresh;
    try {
      fresh = await _token(oauth, {
        'grant_type': 'refresh_token',
        'client_id': oauth.clientId,
        'refresh_token': t.refresh!,
        // No scope: the original grant's scopes stay. Asking for more
        // (e.g. after the app added one) would get the refresh refused.
      });
    } on ChartFoxAuthException catch (e) {
      // Offline: try again later, keep the login.
      if (e.error == ChartFoxAuthError.offline) return null;
      rethrow;
    }
    if (fresh == null) {
      await logout();
      return null;
    }
    final withName = fresh.withName(t.userName);
    await _save(withName);
    return withName;
  }

  /// `null` when ChartFox refuses the grant.
  Future<ChartFoxTokens?> _token(
    OAuthClient oauth,
    Map<String, String> form,
  ) async {
    final http.Response r;
    try {
      r = await _client
          .post(
            oauth.tokenUrl,
            headers: {'Accept': 'application/json'},
            body: form,
          )
          .timeout(const Duration(seconds: 20));
    } on Object catch (e) {
      if (e is http.ClientException || e is TimeoutException) {
        throw const ChartFoxAuthException(ChartFoxAuthError.offline);
      }
      rethrow;
    }
    if (r.statusCode >= 400 && r.statusCode < 500) return null;
    if (r.statusCode != 200) {
      throw const ChartFoxAuthException(ChartFoxAuthError.failed);
    }
    final j = jsonDecode(r.body);
    if (j is! Map || j['access_token'] is! String) {
      throw const ChartFoxAuthException(ChartFoxAuthError.failed);
    }
    final seconds = (j['expires_in'] as num?)?.toInt() ?? 3600;
    return ChartFoxTokens(
      access: j['access_token'] as String,
      refresh: j['refresh_token'] as String?,
      expiresAt: _now().add(Duration(seconds: seconds)),
    );
  }

  /// The account name for the settings; failures don't matter.
  Future<String?> _userName(OAuthClient oauth, String access) async {
    try {
      final r = await _client.get(
        oauth.apiUrl.resolve('/v2/user'),
        headers: {
          'Authorization': 'Bearer $access',
          'Accept': 'application/json',
        },
      );
      if (r.statusCode != 200) return null;
      final j = jsonDecode(r.body);
      final user = j is Map && j['data'] is Map ? j['data'] as Map : j;
      if (user is! Map) return null;
      final name = user['name'] ?? user['display_name'] ?? user['username'];
      return name is String && name.isNotEmpty ? name : null;
    } on Object {
      return null;
    }
  }

  Future<void> _save(ChartFoxTokens t) async {
    _tokens = t;
    _loaded = true;
    await store.write(t.encode());
    notifyListeners();
  }

  Future<void> logout() async {
    _tokens = null;
    await store.delete();
    notifyListeners();
  }

  @override
  void dispose() {
    config.removeListener(notifyListeners);
    super.dispose();
  }
}
