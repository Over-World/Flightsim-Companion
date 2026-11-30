import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// A paired tablet. Only a hash of its token is kept.
class PairedDevice {
  const PairedDevice({
    required this.id,
    required this.name,
    required this.tokenHash,
    required this.pairedAt,
    this.lastSeen,
  });

  final String id;
  final String name;
  final String tokenHash;
  final DateTime pairedAt;
  final DateTime? lastSeen;

  PairedDevice seen(DateTime at) => PairedDevice(
    id: id,
    name: name,
    tokenHash: tokenHash,
    pairedAt: pairedAt,
    lastSeen: at,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'tokenHash': tokenHash,
    'pairedAt': pairedAt.toIso8601String(),
    'lastSeen': ?lastSeen?.toIso8601String(),
  };

  static PairedDevice? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], name = j['name'], hash = j['tokenHash'];
    final paired = DateTime.tryParse('${j['pairedAt']}');
    if (id is! String || name is! String || hash is! String || paired == null) {
      return null;
    }
    return PairedDevice(
      id: id,
      name: name,
      tokenHash: hash,
      pairedAt: paired,
      lastSeen: DateTime.tryParse('${j['lastSeen']}'),
    );
  }
}

/// Pairing codes and the tokens of paired tablets, stored in [file].
///
/// The code shown in the bridge window is six random digits, valid for
/// [codeLifetime] and replaced after a successful pairing or
/// [maxAttempts] wrong tries, so it can't be guessed.
class PairingStore {
  PairingStore(
    this.file, {
    this.codeLifetime = const Duration(minutes: 10),
    this.maxAttempts = 5,
    DateTime Function()? clock,
    Random? random,
  }) : _now = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final File file;
  final Duration codeLifetime;
  final int maxAttempts;
  final DateTime Function() _now;
  final Random _random;

  final _devices = <PairedDevice>[];
  String _code = '';
  DateTime _codeIssued = DateTime(0);
  int _attempts = 0;
  final _changes = StreamController<void>.broadcast();

  /// Fires when devices or the code change.
  Stream<void> get changes => _changes.stream;

  List<PairedDevice> get devices => List.unmodifiable(_devices);

  /// The current code; a new one once the old one expired.
  String get code {
    if (_code.isEmpty || _now().difference(_codeIssued) >= codeLifetime) {
      _newCode(notify: false);
    }
    return _code;
  }

  DateTime get codeExpires => _codeIssued.add(codeLifetime);

  Future<void> load() async {
    _devices.clear();
    if (!await file.exists()) return;
    try {
      final json = jsonDecode(await file.readAsString());
      if (json is Map && json['devices'] is List) {
        _devices.addAll(
          (json['devices'] as List).map(PairedDevice.fromJson).nonNulls,
        );
      }
    } on FormatException {
      // A broken file means: nothing paired.
    }
  }

  Future<void> _save() async {
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({
        'devices': [for (final d in _devices) d.toJson()],
      }),
    );
  }

  void newCode() => _newCode(notify: true);

  void _newCode({required bool notify}) {
    _code = List.generate(6, (_) => _random.nextInt(10)).join();
    _codeIssued = _now();
    _attempts = 0;
    if (notify) _changes.add(null);
  }

  /// A new token for [device] if [code] is right, else `null`.
  Future<String?> redeem(String code, String device) async {
    final current = this.code;
    if (code.trim() != current) {
      if (++_attempts >= maxAttempts) newCode();
      return null;
    }
    final token = _token();
    _devices.add(
      PairedDevice(
        id: _token().substring(0, 12),
        name: device.trim().isEmpty ? 'Tablet' : device.trim(),
        tokenHash: _hash(token),
        pairedAt: _now(),
        lastSeen: _now(),
      ),
    );
    newCode();
    await _save();
    return token;
  }

  /// The device a token belongs to, `null` for an unknown token.
  Future<PairedDevice?> verify(String token) async {
    if (token.isEmpty) return null;
    final hash = _hash(token);
    final i = _devices.indexWhere((d) => d.tokenHash == hash);
    if (i < 0) return null;
    _devices[i] = _devices[i].seen(_now());
    await _save();
    _changes.add(null);
    return _devices[i];
  }

  Future<void> revoke(String id) async {
    _devices.removeWhere((d) => d.id == id);
    await _save();
    _changes.add(null);
  }

  String _token() => base64Url
      .encode(List.generate(32, (_) => _random.nextInt(256)))
      .replaceAll('=', '');

  static String _hash(String token) =>
      sha256.convert(utf8.encode(token)).toString();

  Future<void> dispose() => _changes.close();
}
