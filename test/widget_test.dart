import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/app/app.dart';
import 'package:unicgp/app/router.dart';
import 'package:unicgp/core/session/session_storage.dart';
import 'package:unicgp/core/session/session_store.dart';
import 'package:unicgp/features/assistant/presentation/bundle_checkout_screen.dart';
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

    expect(find.text('掌上客货邮'), findsOneWidget);
    expect(find.text('想去哪里，做什么？'), findsOneWidget);
    expect(find.text('寄货、查件、购物和公交，点一下就开始'), findsOneWidget);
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
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);

    await tester.tap(find.text('立即购买'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('客户登录'));
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('山货商城'), findsOneWidget);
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
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);

    await tester.tap(find.text('立即购买'));
    await tester.pumpAndSettle();
    expect(find.text('确认订单'), findsOneWidget);
    expect(find.text('配送助手'), findsOneWidget);
    expect(find.textContaining('停止接单'), findsOneWidget);
    expect(find.text('叶菜等生鲜到货后建议24小时内取货。'), findsOneWidget);
    await tester.tap(find.text('提交订单'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final store = container.read(demoStoreProvider);
    expect(store.productOrders.first.quantity, 2);
    expect(store.productOrders.first.amount, 136);
    expect(store.products.first.stock, 196);
    expect(find.text('确认订单'), findsNothing);
    expect(find.byType(ShoppingOrderDetailScreen), findsOneWidget);
    expect(find.text(store.productOrders.first.orderNo), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('商品介绍'), findsOneWidget);
    expect(find.text('¥136.00'), findsOneWidget);
  });

  testWidgets('guest guide creates a bundle order after customer login', (
    tester,
  ) async {
    await tester.pumpWidget(guestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI导购'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('周末家庭聚餐'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('确认组合清单'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认组合清单'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('客户登录'));
    await tester.pumpAndSettle();

    expect(find.text('确认组合订单'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('配送助手'),
      120,
      scrollable: find.descendant(
        of: find.byType(BundleCheckoutScreen),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      ),
    );
    expect(find.text('配送助手'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('提交组合订单'),
      120,
      scrollable: find.descendant(
        of: find.byType(BundleCheckoutScreen),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('提交组合订单'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShoppingOrderDetailScreen)),
    );
    final order = container.read(demoStoreProvider).productOrders.first;
    expect(order.quantity, 4);
    expect(order.bundleItems.length, 4);
    expect(find.text('组合清单'), findsOneWidget);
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
