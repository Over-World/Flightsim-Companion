import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The token from pairing with the desktop bridge.
abstract interface class BridgeTokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Android Keystore-backed storage.
class SecureBridgeTokenStore implements BridgeTokenStore {
  const SecureBridgeTokenStore();

  static const _key = 'bridgeToken';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}

/// For tests.
class MemoryBridgeTokenStore implements BridgeTokenStore {
  MemoryBridgeTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String t) async => token = t;
  @override
  Future<void> delete() async => token = null;
}
