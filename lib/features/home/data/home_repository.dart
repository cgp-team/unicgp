import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/home/domain/home_models.dart';

final memberProfileProvider = FutureProvider<MemberProfile?>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (auth.status != AuthStatus.authenticated) return null;
  final store = ref.watch(demoStoreProvider);
  final session = auth.session!;
  if (session.role == AppRole.driver) {
    final driver = store.driverProfile;
    return MemberProfile(
      id: driver.driverId,
      nickname: driver.name,
      avatar: null,
      mobile: driver.mobile,
    );
  }
  if (session.role == AppRole.farmer) {
    return MemberProfile(
      id: session.userId,
      nickname: session.userId == 3 ? '李师傅家庭农场' : '陈姐生态农场',
      avatar: null,
      mobile: session.userId == 3 ? '13700137000' : '13500135000',
    );
  }
  if (session.role == AppRole.station) {
    return const MemberProfile(
      id: 4,
      nickname: '南坪自提点',
      avatar: null,
      mobile: '13600136000',
    );
  }
  return store.customerProfile;
});

final noticesProvider = FutureProvider<List<Notice>>(
  (ref) => ref.watch(demoStoreProvider).notices,
);
