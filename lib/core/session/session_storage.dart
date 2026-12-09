import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as secure;
import 'package:flutter_secure_storage_ohos/flutter_secure_storage_ohos.dart'
    as ohos;

abstract interface class SessionStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureSessionStorage implements SessionStorage {
  const SecureSessionStorage();

  static const _key = 'unicgp.session.v1';
  static const _secureStorage = secure.FlutterSecureStorage(
    aOptions: secure.AndroidOptions(encryptedSharedPreferences: true),
    iOptions: secure.IOSOptions(
        accessibility: secure.KeychainAccessibility.first_unlock),
  );
  static const _ohosStorage = ohos.FlutterSecureStorage();

  bool get _isOhos => !kIsWeb && Platform.operatingSystem == 'ohos';

  @override
  Future<String?> read() =>
      _isOhos ? _ohosStorage.read(key: _key) : _secureStorage.read(key: _key);

  @override
  Future<void> write(String value) => _isOhos
      ? _ohosStorage.write(key: _key, value: value)
      : _secureStorage.write(key: _key, value: value);

  @override
  Future<void> delete() => _isOhos
      ? _ohosStorage.delete(key: _key)
      : _secureStorage.delete(key: _key);
}
