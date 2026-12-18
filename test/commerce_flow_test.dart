import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

void main() {
  test('pending payment releases stock and capacity after expiry', () {
    var now = DateTime(2026, 12, 17, 9);
    final store = DemoStore(clock: () => now);
    final product = store.products.singleWhere((item) => item.id == 13);
    store.addToCart(product, variantId: 'v13-500', quantity: 2);

    final order = store.checkoutCart(pickupStation: '南坪自提点');

    expect(order.statusName, '待支付');
    expect(order.paymentStatus, '待支付');
    expect(order.reservationExpiresAt, now.add(const Duration(minutes: 15)));
    expect(
      store.products
          .singleWhere((item) => item.id == 13)
          .variantById('v13-500')
          ?.stock,
      22,
    );
    expect(store.deliveryRoutes.first.reservedCapacity, 2);

    now = now.add(const Duration(minutes: 16));
    store.expireReservations();

    expect(order.statusName, '已取消');
    expect(order.paymentStatus, '未支付');
    expect(
      store.products
          .singleWhere((item) => item.id == 13)
          .variantById('v13-500')
          ?.stock,
      24,
    );
    expect(store.deliveryRoutes.first.reservedCapacity, 0);
  });

  test('multi-farmer order completes fulfillment refund and restore', () async {
    var now = DateTime(2026, 12, 17, 9);
    final storage = MemoryDemoStorage();
    final store = DemoStore(storage: storage, clock: () => now);
    store.addToCart(
      store.products.singleWhere((item) => item.id == 13),
      variantId: 'v13-500',
      quantity: 2,
    );
    store.addToCart(
      store.products.singleWhere((item) => item.id == 14),
      variantId: 'v14-300',
    );

    final order = store.checkoutCart(pickupStation: '南坪自提点');
    expect(order.farmerSuborders.length, 2);
    expect(store.cart, isEmpty);
    store.payProductOrder(order.orderNo);
    for (final suborder in order.farmerSuborders) {
      expect(
        store.farmerOrderAction(
          farmerId: suborder.farmerId,
          orderNo: order.orderNo,
          suborderId: suborder.id,
          action: 'accept',
        ),
        isTrue,
      );
      expect(
        store.farmerOrderAction(
          farmerId: suborder.farmerId,
          orderNo: order.orderNo,
          suborderId: suborder.id,
          action: 'ready',
        ),
        isTrue,
      );
    }
    expect(order.statusName, '待交接');
    expect(order.pickup, isNull);
    expect(store.stationHandover(order.orderNo), isTrue);
    expect(store.stationArrive(order.orderNo), isTrue);
    expect(order.statusName, '待自提');
    expect(order.pickup, isNotNull);
    expect(store.verifyPickup('wrong', orderNo: order.orderNo), isFalse);
    expect(
      store.verifyPickup(order.pickup!.code, orderNo: order.orderNo),
      isTrue,
    );
    expect(order.statusName, '已完成');
    final eventCount = order.timeline.length;
    expect(
      store.verifyPickup(order.pickup!.code, orderNo: order.orderNo),
      isTrue,
    );
    expect(order.timeline.length, eventCount);

    final refund = store.requestRefund(
      orderNo: order.orderNo,
      reason: '坏果/腐损',
      description: '自提后发现部分商品损坏',
    );
    expect(store.reviewRefund(refund.id, approve: true), isTrue);
    expect(store.reviewRefund(refund.id, approve: true), isFalse);
    expect(order.paymentStatus, '演示退款');
    expect(store.deliveryRoutes.first.reservedCapacity, 0);
    expect(
      store.products
          .singleWhere((item) => item.id == 13)
          .variantById('v13-500')
          ?.stock,
      24,
    );

    await store.persisted;
    final restored = DemoStore(storage: storage, clock: () => now);
    await restored.restored;
    expect(restored.productOrders.first.orderNo, order.orderNo);
    expect(restored.productOrders.first.statusName, '已退款');
    expect(restored.refundFor(order.orderNo)?.status, '已退款');
    expect(restored.cart, isEmpty);
    expect(restored.deliveryRoutes.first.reservedCapacity, 0);
    expect(restored.notifications.first.orderNo, order.orderNo);
  });

  test('capacity and cancelled schedule reject checkout without stock changes',
      () {
    final store = DemoStore(clock: () => DateTime(2026, 12, 17, 9));
    final product = store.products.singleWhere((item) => item.id == 13);
    store.updateFarmerStock(
      farmerId: 3,
      productId: 13,
      variantId: 'v13-500',
      stock: 30,
    );
    store.addToCart(product, variantId: 'v13-500', quantity: 30);
    store.updateDeliveryRoute(
      id: 'JJ-NP',
      cutoffTime: '11:00',
      arrivalTime: '16:00',
      fee: 3,
      extraItemFee: 0.5,
      capacity: 2,
      operatingWeekdays: const [1, 2, 3, 4, 5, 6, 7],
      cancelled: false,
    );
    final orderCount = store.productOrders.length;

    expect(
      () => store.checkoutCart(pickupStation: '南坪自提点'),
      throwsA(isA<StateError>().having(
        (error) => error.message,
        'message',
        contains('容量不足'),
      )),
    );
    expect(store.productOrders.length, orderCount);
    expect(store.products.singleWhere((item) => item.id == 13).stock, 42);
    store.updateDeliveryRoute(
      id: 'JJ-NP',
      cutoffTime: '11:00',
      arrivalTime: '16:00',
      fee: 3,
      extraItemFee: 0.5,
      capacity: 40,
      operatingWeekdays: const [1, 2, 3, 4, 5, 6, 7],
      cancelled: true,
    );
    expect(
      () => store.checkoutCart(pickupStation: '南坪自提点'),
      throwsStateError,
    );
    expect(store.deliveryRoutes.first.reservedCapacity, 0);
  });
}
