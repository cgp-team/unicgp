import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_storage.dart';

final sessionStorageProvider = Provider<SessionStorage>(
  (ref) => const SecureSessionStorage(),
);

final sessionStoreProvider = Provider<SessionStore>((ref) {
  final store = SessionStore(ref.watch(sessionStorageProvider));
  ref.onDispose(store.dispose);
  return store;
});

class SessionStore extends ChangeNotifier {
  SessionStore(this._storage);

  final SessionStorage _storage;
  AuthSession? _session;
  bool _initialized = false;
  bool _restoring = false;

  AuthSession? get session => _session;
  bool get initialized => _initialized;

  Future<void> restore() async {
    if (_restoring) return;
    _restoring = true;
    try {
      final raw = await _storage.read();
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('会话格式无效');
        }
        _session = AuthSession.fromJson(decoded);
      }
    } on Object {
      _session = null;
      try {
        await _storage.delete();
      } on Object {
        // Storage failures still leave the in-memory session signed out.
      }
    } finally {
      _initialized = true;
      _restoring = false;
      notifyListeners();
    }
  }

  Future<void> save(AuthSession session) async {
    await _storage.write(jsonEncode(session.toJson()));
    _session = session;
    _initialized = true;
    notifyListeners();
  }

  Future<void> clear() async {
    try {
      await _storage.delete();
    } finally {
      _session = null;
      _initialized = true;
      notifyListeners();
    }
  }
}
