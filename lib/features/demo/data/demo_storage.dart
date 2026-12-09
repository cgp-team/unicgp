import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as secure;
import 'package:flutter_secure_storage_ohos/flutter_secure_storage_ohos.dart'
    as ohos;

abstract interface class DemoStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

final demoStorageProvider = Provider<DemoStorage>(
  (ref) => const SecureDemoStorage(),
);

class SecureDemoStorage implements DemoStorage {
  const SecureDemoStorage();

  static const _storage = secure.FlutterSecureStorage(
    aOptions: secure.AndroidOptions(encryptedSharedPreferences: true),
    iOptions: secure.IOSOptions(
      accessibility: secure.KeychainAccessibility.first_unlock,
    ),
  );
  static const _ohosStorage = ohos.FlutterSecureStorage();

  bool get _isOhos => !kIsWeb && Platform.operatingSystem == 'ohos';

  @override
  Future<String?> read(String key) =>
      _isOhos ? _ohosStorage.read(key: key) : _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _isOhos
      ? _ohosStorage.write(key: key, value: value)
      : _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) =>
      _isOhos ? _ohosStorage.delete(key: key) : _storage.delete(key: key);
}

class MemoryDemoStorage implements DemoStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
