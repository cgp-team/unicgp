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
      isFalse,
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

  test('route editor updates endpoints and service date with validation', () {
    final store = DemoStore(clock: () => DateTime(2026, 12, 18, 9));
    final updated = store.updateDeliveryRoute(
      id: 'JJ-NP',
      origin: '江津区新服务站',
      destination: '南坪新自提点',
      serviceDate: '2026-12-20',
      cutoffTime: '10:30',
      arrivalTime: '15:30',
      fee: 4,
      extraItemFee: 0.8,
      capacity: 30,
      operatingWeekdays: const [6, 7],
      cancelled: false,
    );

    expect(updated.origin, '江津区新服务站');
    expect(updated.destination, '南坪新自提点');
    expect(updated.serviceDate, '2026-12-20');
    expect(updated.operatingWeekdays, const [6, 7]);

    final cleared = store.updateDeliveryRoute(
      id: 'JJ-NP',
      serviceDate: null,
      clearServiceDate: true,
      cutoffTime: updated.cutoffTime,
      arrivalTime: updated.arrivalTime,
      fee: updated.fee,
      extraItemFee: updated.extraItemFee,
      capacity: updated.capacity,
      operatingWeekdays: updated.operatingWeekdays,
      cancelled: updated.cancelled,
    );
    expect(cleared.serviceDate, isNull);
    expect(
      () => store.updateDeliveryRoute(
        id: 'JJ-NP',
        serviceDate: '2026-02-30',
        cutoffTime: updated.cutoffTime,
        arrivalTime: updated.arrivalTime,
        fee: updated.fee,
        extraItemFee: updated.extraItemFee,
        capacity: updated.capacity,
        operatingWeekdays: updated.operatingWeekdays,
        cancelled: updated.cancelled,
      ),
      throwsStateError,
    );
  });

  test('checkout quotes the latest variant specification and price', () {
    final store = DemoStore(clock: () => DateTime(2026, 12, 18, 9));
    store.addToCart(
      store.products.singleWhere((item) => item.id == 13),
      variantId: 'v13-500',
      quantity: 2,
    );
    store.saveFarmerProduct(
      farmerId: 3,
      productId: 13,
      variantId: 'v13-500',
      name: '江津现采莲蓬',
      origin: '江津区',
      specification: '500克精选装',
      price: 23.5,
      unit: '份',
      stock: 20,
      routeId: 'JJ-NP',
      batchId: 'JJ-LP-NEW',
      batchLabel: '新采摘批次（演示）',
    );

    final order = store.checkoutCart(pickupStation: '南坪自提点');
    expect(order.items.single.unitPrice, 23.5);
    expect(order.items.single.specification, '500克精选装');
    expect(order.items.single.batchId, 'JJ-LP-NEW');
    expect(order.amount, 50.5);
  });

  test('shopping order follows assigned shift departure and completion',
      () async {
    final storage = MemoryDemoStorage();
    final store = DemoStore(
      storage: storage,
      clock: () => DateTime(2026, 12, 18, 9),
    );
    store.addToCart(
      store.products.singleWhere((item) => item.id == 13),
      variantId: 'v13-500',
    );
    final order = store.checkoutCart(pickupStation: '南坪自提点');
    store.payProductOrder(order.orderNo);
    final suborder = order.farmerSuborders.single;
    store.farmerOrderAction(
      farmerId: 3,
      orderNo: order.orderNo,
      suborderId: suborder.id,
      action: 'accept',
    );
    store.farmerOrderAction(
      farmerId: 3,
      orderNo: order.orderNo,
      suborderId: suborder.id,
      action: 'ready',
    );

    final shiftId = order.shiftId;
    expect(shiftId, isNotNull);
    final handover = store.handovers.singleWhere(
      (item) => item.orderNo == order.orderNo,
    );
    expect(handover.shiftId, shiftId);

    store.advanceShift(shiftId!);
    expect(order.statusName, '运输中');
    expect(
        store.shifts.singleWhere((item) => item.shiftId == shiftId).status, 1);

    store.advanceShift(shiftId);
    expect(order.statusName, '待自提');
    expect(order.pickup, isNotNull);
    await store.persisted;

    final restored = DemoStore(storage: storage);
    await restored.restored;
    final restoredOrder = restored.productOrders.singleWhere(
      (item) => item.orderNo == order.orderNo,
    );
    expect(restoredOrder.shiftId, shiftId);
    expect(restoredOrder.statusName, '待自提');
    expect(
      restored.handovers
          .singleWhere((item) => item.orderNo == order.orderNo)
          .shiftId,
      shiftId,
    );
  });
}
