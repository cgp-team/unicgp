import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/network/api_exception.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

void main() {
  test('local data restores and reset clears every saved key', () async {
    final storage = MemoryDemoStorage();
    final store = DemoStore(storage: storage);
    store.toggleFavorite(1);
    store.addRecentSearch('HY20261203001');
    store.savePreferences(
      taste: '清淡饮食',
      pickup: '重邮明志苑驿站',
      seasonalAlerts: true,
    );
    store.saveProfile(nickname: '测试昵称', avatar: '/tmp/avatar.jpg');
    store.changePassword(DemoAccounts.customerMobile, '123456', '654321');
    await store.saveSendDraft({
      'cargo': '手工红薯粉',
      'receiver': '陈雨',
      'mobile': '13612345678',
      'type': '生鲜农品',
      'fresh': true,
    });
    store.addAddress('测试收件人', '13800000000', '重庆市测试区', '测试路 1 号');
    store.setDefaultAddress(3);
    store.advanceShift(1);
    store.advanceCargo(
      store.cargoOrders[1].orderNo,
      evidence: const OrderEvidence(
        imagePath: '/tmp/loading.jpg',
        note: '装车已核对',
        time: '刚刚',
      ),
    );
    store.markNotificationRead(1);
    store.addFeedback('测试反馈');

    await store.persisted;
    final restored = DemoStore(storage: storage);
    await restored.restored;
    expect(restored.favoriteProductIds, contains(1));
    expect(restored.recentSearches, contains('HY20261203001'));
    expect(restored.tastePreference, '清淡饮食');
    expect(restored.pickupLocation, '重邮明志苑驿站');
    expect(restored.customerProfile.nickname, '测试昵称');
    expect(restored.customerProfile.avatar, '/tmp/avatar.jpg');
    expect(restored.sendDraft?['cargo'], '手工红薯粉');
    expect(restored.passwordFor(DemoAccounts.customerMobile), '654321');
    expect(
      restored.addresses.singleWhere((item) => item.id == 3).isDefault,
      isTrue,
    );
    expect(restored.shifts.singleWhere((item) => item.shiftId == 1).status, 1);
    expect(restored.cargoOrders[1].loadingEvidence?.note, '装车已核对');
    expect(restored.notifications.singleWhere((item) => item.id == 1).isRead,
        isTrue);
    expect(restored.feedback.first.content, '测试反馈');

    final repository = AuthRepository(store: restored);
    final session = await repository.passwordLogin(
      DemoAccounts.customerMobile,
      '654321',
    );
    expect(session.role.name, 'customer');
    expect(
      () => repository.passwordLogin(DemoAccounts.customerMobile, '123456'),
      throwsA(isA<ApiException>()),
    );

    expect(await restored.clearLocalDemoData(), isTrue);
    expect(storage.values, isEmpty);
    final reset = DemoStore(storage: storage);
    await reset.restored;
    expect(reset.customerProfile.nickname, '李晓明');
    expect(reset.favoriteProductIds, {2, 5});
    expect(reset.passwordFor(DemoAccounts.customerMobile), '123456');
  });
}
