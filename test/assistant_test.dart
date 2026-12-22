import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/assistant/domain/shopping_assistant.dart';
import 'package:unicgp/features/commerce/data/commerce_repository.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

void main() {
  test('guide matches inventory and actual delivery data', () {
    final store = DemoStore();
    final reply = const ShoppingAssistant().answer(
      '有没有江津本地的新鲜莲蓬，后天送到南坪自提点？',
      catalog: store.products,
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 9, 9),
    );

    expect(reply.offers.length, 3);
    expect(reply.products.map((item) => item.farmerId).toSet().length, 2);
    expect(reply.text, contains('2户农户'));
    expect(reply.text, isNot(contains('坏果包赔')));
    expect(reply.offers.first.shipment.serviceDate, '2026-12-11');
    expect(reply.offers.first.shipment.arrival.hour, 16);
    expect(reply.offers.first.shipment.fee, 3);
  });

  test('guide rejects unavailable stations and expired cutoff', () {
    final store = DemoStore();
    const assistant = ShoppingAssistant();
    final wrongStation = assistant.answer(
      '莲蓬后天送到重邮明志苑驿站',
      catalog: store.products,
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 9, 9),
    );
    expect(wrongStation.offers, isEmpty);
    expect(wrongStation.text, contains('不能送达重邮明志苑驿站'));
    expect(
      () => nextService(
        store.deliveryRoutes.first,
        DateTime(2026, 12, 11, 11),
        desiredDate: DateTime(2026, 12, 11),
      ),
      throwsStateError,
    );

    final expired = assistant.answer(
      '莲蓬今天送到南坪',
      catalog: store.products,
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 11, 11),
    );
    expect(expired.offers, isEmpty);
    expect(expired.text, contains('已经截单'));
  });

  test('bundle uses one shipment and real fees without creating orders', () {
    final store = DemoStore();
    final previousOrders = store.productOrders.length;
    final reply = const ShoppingAssistant().answer(
      '3人周末家庭聚餐',
      catalog: store.products,
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 9, 9),
    );

    expect(reply.bundle, isTrue);
    expect(reply.offers.length, greaterThan(1));
    expect(reply.groupQuote?.shipments.length, 1);
    expect(
      reply.groupQuote?.shippingFee,
      6 + reply.offers.length - 1,
    );
    expect(reply.text, isNot(contains('节省')));
    expect(store.productOrders.length, previousOrders);
    expect(store.cartCount, 0);
  });

  test('bundle respects budget and stock', () {
    final store = DemoStore();
    final reply = const ShoppingAssistant().answer(
      '3人，预算100元的家庭聚餐',
      catalog: store.products,
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 9, 9),
    );

    expect(reply.bundle, isTrue);
    expect(reply.offers.length, greaterThan(1));
    expect(reply.groupQuote!.total, lessThanOrEqualTo(100));
    expect(reply.groupQuote!.items.every((item) => item.quantity <= 2), isTrue);
  });

  test('guide does not promise a product without a route', () {
    final store = DemoStore();
    final product = store.products.first.copyWith(routeId: '');
    final reply = const ShoppingAssistant().answer(
      '脆李',
      catalog: [product],
      routes: store.deliveryRoutes,
      now: DateTime(2026, 12, 9, 9),
    );

    expect(reply.offers, isEmpty);
    expect(reply.text, contains('暂未配置可达班次'));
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

  test('seasonal preferences create an opt-in in-app notice', () {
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

  test('multi-farmer bundle restores stock and capacity once', () {
    final store = DemoStore();
    final items = [
      store.products.singleWhere((item) => item.id == 13),
      store.products.singleWhere((item) => item.id == 14),
    ];
    store.addToCart(
      items[0],
      variantId: 'v13-500',
      quantity: 3,
    );
    store.addToCart(items[1]);

    final order = store.checkoutCart(pickupStation: '南坪自提点');
    store.payProductOrder(order.orderNo);

    expect(order.farmerSuborders.length, 2);
    expect(order.quantity, 4);
    final expectedShipping = 3 + 0.5 * (order.quantity - 1);
    expect(order.amount, closeTo(19.9 * 3 + 29.9 + expectedShipping, 0.001));
    expect(order.shippingFee, expectedShipping);
    expect(store.cart, isEmpty);
    expect(
        store.products
            .singleWhere((item) => item.id == 13)
            .variantById('v13-500')
            ?.stock,
        21);
    expect(store.products.singleWhere((item) => item.id == 14).stock, 23);

    store.cancelProductOrder(order.orderNo);
    store.cancelProductOrder(order.orderNo);
    expect(
        store.products
            .singleWhere((item) => item.id == 13)
            .variantById('v13-500')
            ?.stock,
        24);
    expect(store.products.singleWhere((item) => item.id == 14).stock, 24);
    expect(store.deliveryRoutes.first.reservedCapacity, 0);
  });

  test('checkout rejects overselling without changing stock', () {
    final store = DemoStore();
    final product = store.products.first;
    final initialStock = product.stock!;
    final initialOrders = store.productOrders.length;

    store.cart = [
      CartEntry(
        productId: product.id,
        variantId: product.availableVariants.first.id,
        quantity: initialStock + 1,
      ),
    ];
    expect(
      () => store.checkoutCart(pickupStation: store.pickupStations.first),
      throwsStateError,
    );
    expect(store.productOrders.length, initialOrders);
    expect(store.products.first.stock, initialStock);
  });
}
