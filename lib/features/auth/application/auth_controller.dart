import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_store.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';

enum AuthStatus { restoring, unauthenticated, authenticated }

class AuthState {
  const AuthState._(this.status, this.session);

  const AuthState.restoring() : this._(AuthStatus.restoring, null);
  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);
  const AuthState.authenticated(AuthSession session)
      : this._(AuthStatus.authenticated, session);

  final AuthStatus status;
  final AuthSession? session;
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    ref.watch(authRepositoryProvider),
    ref.watch(sessionStoreProvider),
  );
});

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository, this._store)
      : super(const AuthState.restoring()) {
    _store.addListener(_syncFromStore);
    _syncFromStore();
    if (!_store.initialized) unawaited(_store.restore());
  }

  final AuthRepository _repository;
  final SessionStore _store;

  void _syncFromStore() {
    if (!mounted) return;
    final session = _store.session;
    if (!_store.initialized) {
      state = const AuthState.restoring();
    } else if (session == null) {
      state = const AuthState.unauthenticated();
    } else {
      state = AuthState.authenticated(session);
    }
  }

  Future<void> passwordLogin(String mobile, String password) async {
    await _store.save(await _repository.passwordLogin(mobile, password));
  }

  Future<void> smsLogin(String mobile, String code) async {
    await _store.save(await _repository.smsLogin(mobile, code));
  }

  Future<bool> sendSmsCode(String mobile) => _repository.sendSmsCode(mobile);

  Future<void> logout() async {
    try {
      await _repository.logout();
    } finally {
      await _store.clear();
    }
  }

  @override
  void dispose() {
    _store.removeListener(_syncFromStore);
    super.dispose();
  }
}
