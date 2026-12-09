import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/network/api_exception.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

abstract final class DemoAccounts {
  static const customerMobile = '13800138000';
  static const driverMobile = '13900139000';
  static const password = '123456';
  static const smsCode = '123456';
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(store: ref.read(demoStoreProvider)),
);

class AuthRepository {
  const AuthRepository({DemoStore? store}) : _store = store;

  final DemoStore? _store;

  Future<AuthSession> passwordLogin(String mobile, String password) async {
    await _store?.restored;
    if (password != (_store?.passwordFor(mobile) ?? DemoAccounts.password) ||
        !_isDemoMobile(mobile)) {
      throw const ApiException(ApiErrorKind.business, '账号或密码不正确');
    }
    return _session(mobile);
  }

  Future<AuthSession> smsLogin(String mobile, String code) async {
    if (code != DemoAccounts.smsCode || !_isDemoMobile(mobile)) {
      throw const ApiException(ApiErrorKind.business, '手机号或验证码不正确');
    }
    return _session(mobile);
  }

  Future<bool> sendSmsCode(String mobile) async {
    if (!_isDemoMobile(mobile)) {
      throw const ApiException(ApiErrorKind.business, '请使用客户或司机账号');
    }
    return true;
  }

  Future<bool> logout() async => true;

  bool _isDemoMobile(String mobile) {
    return mobile == DemoAccounts.customerMobile ||
        mobile == DemoAccounts.driverMobile;
  }

  AuthSession _session(String mobile) {
    final isDriver = mobile == DemoAccounts.driverMobile;
    return AuthSession(
      userId: isDriver ? 2 : 1,
      accessToken: isDriver ? 'driver-session' : 'customer-session',
      refreshToken: isDriver ? 'driver-refresh' : 'customer-refresh',
      expiresAt: DateTime(2099),
      role: isDriver ? AppRole.driver : AppRole.customer,
    );
  }
}
