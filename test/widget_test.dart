import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/app/app.dart';
import 'package:unicgp/app/router.dart';
import 'package:unicgp/core/session/session_storage.dart';
import 'package:unicgp/core/session/session_store.dart';
import 'package:unicgp/features/commerce/presentation/checkout_screen.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/shopping_orders_screen.dart';

class MemorySessionStorage implements SessionStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}

Widget guestApp() {
  return ProviderScope(
    overrides: [
      sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
      demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
    ],
    child: const UniCgpApp(),
  );
}

void main() {
  testWidgets('a guest starts on the public home instead of login',
      (tester) async {
    await tester.pumpWidget(guestApp());
    await tester.pumpAndSettle();

    expect(find.text('乡邮智联'), findsOneWidget);
    expect(find.text('本地鲜货，按班次自提'), findsOneWidget);
    expect(find.text('选商品、看班次，知道何时何地取货'), findsOneWidget);
    expect(find.text('密码登录'), findsNothing);
    expect(find.text('商城'), findsWidgets);
    expect(find.text('我的'), findsOneWidget);
  });

  testWidgets('mall shows a dismissible login sheet and remains browsable', (
    tester,
  ) async {
    await tester.pumpWidget(guestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('商城')));
    await tester.pumpAndSettle();

    expect(find.text('登录后选购山货'), findsOneWidget);
    expect(find.text('暂不登录'), findsOneWidget);

    await tester.tap(find.text('暂不登录'));
    await tester.pumpAndSettle();

    expect(find.text('登录后选购山货'), findsNothing);
    expect(find.text('高山脆李'), findsOneWidget);
    expect(find.text('密码登录'), findsNothing);

    await tester.tap(find.text('首页'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('商城')));
    await tester.pumpAndSettle();
    expect(find.text('登录后选购山货'), findsNothing);
  });

  testWidgets('customer quick login returns to the signed-in account page', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
        demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container, child: const UniCgpApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('去登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('客户登录'));
    await tester.pumpAndSettle();
    expect(container.read(authControllerProvider).status,
        AuthStatus.authenticated);
    expect(
        container
            .read(routerProvider)
            .routeInformationProvider
            .value
            .uri
            .toString(),
        '/account');
    expect(find.text('李晓明'), findsOneWidget);
    expect(find.text('我的购物'), findsOneWidget);
  });

  testWidgets('account prompts once and keeps an explicit guest login action', (
    tester,
  ) async {
    await tester.pumpWidget(guestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();

    expect(find.text('登录后查看我的信息'), findsOneWidget);
    await tester.tap(find.text('暂不登录'));
    await tester.pumpAndSettle();

    expect(find.text('尚未登录'), findsOneWidget);
    expect(find.byIcon(Icons.login), findsOneWidget);
    expect(find.text('登录'), findsOneWidget);
    expect(find.text('退出登录'), findsNothing);
  });

  testWidgets('login preserves product selection and the return to mall', (
    tester,
  ) async {
    await tester.pumpWidget(guestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('商城')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('暂不登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('高山脆李'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    final increase = find.byTooltip('增加数量');
    await tester.scrollUntilVisible(increase, 150);
    await tester.tap(increase);
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);

    await tester.tap(find.text('去结算'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('客户登录'));
    await tester.pumpAndSettle();
    expect(find.text('确认订单'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('136.00').first);
    expect(find.textContaining('136.00'), findsWidgets);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('购物车 · 2件'), findsOneWidget);
    expect(find.text('商品小计'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('customer can adjust quantity and place a product order', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
        demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container, child: const UniCgpApp()));
    await tester.pumpAndSettle();
    await container
        .read(authControllerProvider.notifier)
        .passwordLogin(DemoAccounts.customerMobile, DemoAccounts.password);
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/product/1');
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    final increase = find.byTooltip('增加数量');
    await tester.scrollUntilVisible(increase, 150);
    await tester.tap(increase);
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);

    await tester.tap(find.text('去结算'));
    await tester.pumpAndSettle();
    expect(find.text('确认订单'), findsOneWidget);
    expect(find.text('配送信息'), findsOneWidget);
    expect(find.textContaining('截单'), findsWidgets);
    expect(find.textContaining('取货期限'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('锁定库存并生成待支付订单'),
      150,
      scrollable: find.descendant(
        of: find.byType(CheckoutScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('锁定库存并生成待支付订单'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('确认演示支付 ¥143.00'),
      150,
      scrollable: find.descendant(
        of: find.byType(ShoppingOrderDetailScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('确认演示支付 ¥143.00'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final store = container.read(demoStoreProvider);
    expect(store.productOrders.first.quantity, 2);
    expect(store.productOrders.first.amount, 143);
    expect(store.productOrders.first.paymentStatus, '演示支付');
    expect(store.products.first.stock, 196);
    expect(find.text('确认订单'), findsNothing);
    expect(find.byType(ShoppingOrderDetailScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(store.productOrders.first.orderNo),
      -150,
      scrollable: find.descendant(
        of: find.byType(ShoppingOrderDetailScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text(store.productOrders.first.orderNo), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('配送进度'),
      150,
      scrollable: find.descendant(
        of: find.byType(ShoppingOrderDetailScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('配送进度'), findsOneWidget);
  });

  testWidgets('guest guide creates a bundle order after customer login', (
    tester,
  ) async {
    await tester.pumpWidget(guestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('智能导购'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('周末家庭聚餐'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('确认加购并结算'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认加购并结算'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('客户登录'));
    await tester.pumpAndSettle();

    expect(find.text('确认订单'), findsOneWidget);
    expect(find.byType(CheckoutScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('配送信息'),
      150,
      scrollable: find.descendant(
        of: find.byType(CheckoutScreen),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('配送信息'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('锁定库存并生成待支付订单'),
      150,
      scrollable: find.descendant(
        of: find.byType(CheckoutScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('锁定库存并生成待支付订单'));
    await tester.pumpAndSettle();
    if (find.text('继续锁单').evaluate().isNotEmpty) {
      await tester.tap(find.text('继续锁单'));
      await tester.pumpAndSettle();
    }

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShoppingOrderDetailScreen)),
    );
    final order = container.read(demoStoreProvider).productOrders.first;
    expect(order.items.length, greaterThan(1));
    expect(order.shipments.length, 1);
    expect(order.statusName, '待支付');
    expect(
      order.quantity,
      order.items.fold<int>(0, (sum, item) => sum + item.quantity),
    );
    await tester.scrollUntilVisible(
      find.text('确认演示支付 ¥${order.amount.toStringAsFixed(2)}'),
      150,
      scrollable: find.descendant(
        of: find.byType(ShoppingOrderDetailScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.ensureVisible(
      find.text('确认演示支付 ¥${order.amount.toStringAsFixed(2)}'),
    );
    await tester.tap(find.text('确认演示支付 ¥${order.amount.toStringAsFixed(2)}'));
    await tester.pumpAndSettle();
    expect(order.paymentStatus, '演示支付');
    expect(find.text('配送进度'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('parcel deep link opens the query tab after login',
      (tester) async {
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
        demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container, child: const UniCgpApp()));
    await tester.pumpAndSettle();
    await container
        .read(authControllerProvider.notifier)
        .passwordLogin(DemoAccounts.customerMobile, DemoAccounts.password);
    await tester.pumpAndSettle();

    container.read(routerProvider).go('/parcel?tab=query');
    await tester.pumpAndSettle();

    expect(find.text('运单号或购物订单号'), findsOneWidget);
    expect(find.text('最近查询'), findsNothing);

    await tester.enterText(find.byType(TextField), 'UNKNOWN');
    await tester.pump();
    await tester.tap(
      find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    await tester.pump();
    expect(find.text('未找到这个单号'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'H');
    await tester.pump();
    expect(find.text('未找到这个单号'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
