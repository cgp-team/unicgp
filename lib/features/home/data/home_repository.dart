import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/home/domain/home_models.dart';

final memberProfileProvider = FutureProvider<MemberProfile?>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (auth.status != AuthStatus.authenticated) return null;
  final store = ref.watch(demoStoreProvider);
  if (auth.session?.role == AppRole.driver) {
    final driver = store.driverProfile;
    return MemberProfile(
      id: driver.driverId,
      nickname: driver.name,
      avatar: null,
      mobile: driver.mobile,
    );
  }
  return store.customerProfile;
});

final noticesProvider = FutureProvider<List<Notice>>(
  (ref) => ref.watch(demoStoreProvider).notices,
);
