import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';

final driverAccessProvider = FutureProvider<DriverProfile?>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (auth.status != AuthStatus.authenticated ||
      auth.session?.role != AppRole.driver) {
    return null;
  }
  return ref.watch(demoStoreProvider).driverProfile;
});

final driverWorkspaceProvider =
    FutureProvider.autoDispose<DriverWorkspace>((ref) {
  final store = ref.watch(demoStoreProvider);
  return DriverWorkspace(profile: store.driverProfile, shifts: store.shifts);
});
