import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/assistant/domain/shopping_assistant.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

void main() {
  test('guide combines local farmer demand with delivery details', () {
    final store = DemoStore();
    final reply = const ShoppingAssistant().answer(
      '有没有江津本地的新鲜莲蓬，后天送到南坪自提点？',
      catalog: store.products,
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 9),
    );

    expect(reply.text, contains('3户农户'));
    expect(reply.products.length, 3);
    expect(reply.products.map((item) => item.farmerName).toSet().length, 3);
    expect(reply.text, contains('12月11日'));
    expect(reply.text, contains('16:00'));
    expect(reply.text, contains('运费3元'));
  });

  test('bundle checkout creates one order and reduces each stock', () {
    final store = DemoStore();
    final reply = const ShoppingAssistant().answer(
      '准备周末家庭聚餐，配几个农家菜',
      catalog: store.products,
    );
    final previousStock = [for (final item in reply.products) item.stock!];
    final subtotal = reply.products.fold<double>(
      0,
      (sum, item) => sum + (item.price?.toDouble() ?? 0),
    );

    expect(reply.bundle, isTrue);
    expect(reply.products.length, 4);
    store.prepareBundle(reply.products);
    expect(store.pendingBundleProducts.length, 4);
    final order = store.placeProductBundle(
      store.pendingBundleProducts,
      '重庆市南岸区测试自提点',
    );

    expect(order.quantity, 4);
    expect(order.amount, subtotal + 3);
    expect(order.shippingFee, 3);
    expect(order.bundleItems.length, 4);
    expect(store.pendingBundleProductIds, isEmpty);
    for (var index = 0; index < reply.products.length; index++) {
      final item = store.products.singleWhere(
        (product) => product.id == reply.products[index].id,
      );
      expect(item.stock, previousStock[index] - 1);
    }
    expect(store.productOrders.first.orderNo, order.orderNo);
    expect(store.notifications.first.orderNo, order.orderNo);
  });

  test('bundle quantities and removals update totals and stock restoration',
      () {
    final store = DemoStore();
    final reply = const ShoppingAssistant().answer(
      '准备周末家庭聚餐',
      catalog: store.products,
    );
    store.prepareBundle(reply.products);
    final changed = reply.products.first;
    final removed = reply.products[1];
    store.updateBundleQuantity(changed.id, 3);
    store.updateBundleQuantity(changed.id, changed.stock! + 1);
    store.removeBundleProduct(removed.id);

    expect(store.pendingBundleQuantity(changed), 3);
    expect(store.pendingBundleProducts.length, 3);
    final order = store.placeProductBundle(
      store.pendingBundleProducts,
      '测试地址',
    );
    expect(order.quantity, 5);
    expect(order.bundleQuantities[changed.id], 3);
    expect(order.bundleItems.length, 3);
    store.cancelProductOrder(order.orderNo);
    for (final item in reply.products) {
      final current =
          store.products.singleWhere((entry) => entry.id == item.id);
      expect(current.stock, item.stock);
    }
  });

  test('product assistant exposes traceability without inventing certificates',
      () {
    final store = DemoStore();
    final product = store.products.first;
    final answer = const ShoppingAssistant().answer(
      '是否无农药？',
      catalog: store.products,
      product: product,
    );
    final trace = const ShoppingAssistant().answer(
      '查看溯源',
      catalog: store.products,
      product: product,
    );

    expect(answer.text, contains('不能'));
    expect(answer.traceability, isTrue);
    expect(trace.traceability, isTrue);
  });

  test('seasonal preferences change recommendations and create in-app notice',
      () {
    final store = DemoStore();
    final unread = store.unreadCount;

    store.savePreferences(
      taste: '清淡饮食',
      pickup: '重邮明志苑驿站',
      seasonalAlerts: true,
    );

    expect(store.tastePreference, '清淡饮食');
    expect(store.pickupLocation, '重邮明志苑驿站');
    expect(store.seasonalProducts.first.name, '土鸡蛋30枚装');
    expect(store.unreadCount, unread + 1);
    expect(store.notifications.first.body, contains('重邮明志苑驿站'));
    expect(store.notifications.first.orderNo, isNull);
  });

  test('cancelling orders restores stock once and rejects overselling', () {
    final store = DemoStore();
    final product = store.products.first;
    final initialStock = product.stock!;
    final initialOrders = store.productOrders.length;
    expect(
      () => store.placeProductOrder(product, initialStock + 1, '测试地址'),
      throwsStateError,
    );
    expect(store.productOrders.length, initialOrders);
    expect(store.products.first.stock, initialStock);

    final single = store.placeProductOrder(product, 2, '测试地址');
    expect(store.products.first.stock, initialStock - 2);
    store.cancelProductOrder(single.orderNo);
    expect(store.products.first.stock, initialStock);
    store.cancelProductOrder(single.orderNo);
    expect(store.products.first.stock, initialStock);

    final reply = const ShoppingAssistant().answer(
      '准备周末家庭聚餐',
      catalog: store.products,
    );
    store.prepareBundle(reply.products);
    final bundle = store.placeProductBundle(
      store.pendingBundleProducts,
      '测试地址',
    );
    store.cancelProductOrder(bundle.orderNo);
    for (final item in reply.products) {
      final current =
          store.products.singleWhere((entry) => entry.id == item.id);
      expect(current.stock, item.stock);
    }
    expect(bundle.statusName, '已取消');
  });
}
