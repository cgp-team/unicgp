import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/platform/harmony_card_data.dart';
import 'package:unicgp/core/platform/harmony_live_view_data.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

void main() {
  test('card data follows role and never invents an active task', () {
    final store = DemoStore();
    final guest = HarmonyCardData.fromStore(store, null);
    final customer = HarmonyCardData.fromStore(store, AppRole.customer);
    final driver = HarmonyCardData.fromStore(store, AppRole.driver);

    expect(guest.hasTask, isFalse);
    expect(customer.orderNo, store.cargoOrders.first.orderNo);
    expect(customer.nextStop, '南山换乘站');
    expect(driver.route, 'driver');
    expect(driver.nextStop, '云山村服务站');

    store.cargoOrders.first.status = 4;
    final next = HarmonyCardData.fromStore(store, AppRole.customer);
    expect(next.orderNo, 'HY20261202018');
    for (final order in store.cargoOrders) {
      order.status = 4;
    }
    expect(HarmonyCardData.fromStore(store, AppRole.customer).hasTask, isFalse);
  });

  test('live view requires a genuinely active cargo order or shift', () {
    final store = DemoStore();
    final cargo = harmonyLiveViewData(store, AppRole.customer)!;
    expect(cargo['orderNo'], 'HY20261203001');
    expect(cargo['route'], 'parcel');
    expect(cargo['nextStop'], '南山换乘站');
    expect(harmonyLiveViewData(store, AppRole.driver), {'id': 0});
    expect(harmonyLiveViewData(store, null), {'id': 0});

    store.advanceCargo('HY20261203001');
    expect(harmonyLiveViewData(store, AppRole.customer), {'id': 0});
    store.advanceShift(1);
    final shift = harmonyLiveViewData(store, AppRole.driver)!;
    expect(shift['route'], 'driver');
    expect(shift['nextStop'], '竹林乡服务站');
    expect(shift['orderNo'], isEmpty);
  });

  test('deep links accept only supported app destinations', () {
    expect(
      harmonyDeepLinkRoute(Uri.parse('cgp://parcel')),
      '/parcel?tab=query',
    );
    expect(
      harmonyDeepLinkRoute(Uri.parse('cgp://parcel?orderNo=HY20261203001')),
      '/parcel/HY20261203001',
    );
    expect(harmonyDeepLinkRoute(Uri.parse('cgp://send')), '/send');
    expect(harmonyDeepLinkRoute(Uri.parse('cgp://driver')), '/driver');
    expect(harmonyDeepLinkRoute(Uri.parse('https://example.com')), isNull);
    expect(harmonyDeepLinkRoute(Uri.parse('cgp://unknown')), isNull);
    expect(harmonyTargetRoute('parcel', '../settings'), isNull);
    expect(harmonyTargetRoute('parcel', 'a b'), isNull);
  });
}
