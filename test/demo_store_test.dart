import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/network/api_exception.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

void main() {
  test('fixed accounts enter customer and driver roles', () async {
    const repository = AuthRepository();
    final customer = await repository.passwordLogin(
        DemoAccounts.customerMobile, DemoAccounts.password);
    final driver = await repository.passwordLogin(
        DemoAccounts.driverMobile, DemoAccounts.password);

    expect(customer.role, AppRole.customer);
    expect(driver.role, AppRole.driver);
    expect(
      () => repository.passwordLogin(DemoAccounts.customerMobile, 'wrong'),
      throwsA(isA<ApiException>()),
    );
  });

  test('shopping and cargo orders update the shared store', () {
    final store = DemoStore();
    final product = store.products.first;
    final previousStock = product.stock!;
    store.addToCart(product, quantity: 2);
    final shopping = store.checkoutCart(pickupStation: '南坪自提点');
    final cargo = store.createCargoOrder(
      cargoName: '测试货物',
      receiver: '收件人',
      mobile: '13612345678',
      pickup: '云山村服务站',
      delivery: '重庆中心城区站',
      weight: 2,
      itemCount: 1,
    );

    expect(store.products.first.stock, previousStock - 2);
    expect(store.productOrders.first.orderNo, shopping.orderNo);
    expect(store.cargoOrders.first.orderNo, cargo.orderNo);
    expect(cargo.fee, 12);
  });

  test('all storefront products use photographic assets', () {
    final store = DemoStore();
    for (final product in store.products) {
      expect(product.image, endsWith('.jpg'), reason: product.name);
    }
    for (final order in store.productOrders) {
      final product =
          store.products.singleWhere((item) => item.id == order.productId);
      expect(order.image, product.image);
    }
  });

  test('driver actions advance shifts and cargo state', () {
    final store = DemoStore();
    final orderNo = store.cargoOrders.first.orderNo;

    store.advanceShift(1);
    store.advanceCargo(orderNo);

    expect(store.shifts.first.status, 1);
    expect(store.shifts.first.statusName, '在途');
    expect(store.cargoOrders.first.statusName, '已完成');
  });
}
