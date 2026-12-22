import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/shopping_orders_screen.dart';
import 'package:unicgp/features/notification/presentation/notifications_screen.dart';
import 'package:unicgp/features/parcel/presentation/parcel_screen.dart';

void main() {
  testWidgets('message filters include empty and all-read states', (
    tester,
  ) async {
    final store = DemoStore();
    await _pumpMessages(tester, store);
    await tester.tap(find.text('未读'));
    await tester.pumpAndSettle();
    expect(find.text('车辆即将到站'), findsOneWidget);
    expect(find.text('寄件已签收'), findsNothing);

    await tester.tap(find.text('全部已读'));
    await tester.pumpAndSettle();
    expect(find.text('没有未读消息'), findsOneWidget);
    expect(find.text('已全部标为已读'), findsOneWidget);
    final allRead = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '全部已读'),
    );
    expect(allRead.onPressed, isNull);

    await tester.tap(find.text('寄件'));
    await tester.pumpAndSettle();
    expect(find.text('车辆即将到站'), findsOneWidget);
    expect(find.text('寄件已签收'), findsOneWidget);
    expect(find.text('商品已装车'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cargo, shopping and bundle messages open existing orders', (
    tester,
  ) async {
    final store = DemoStore();
    final products = [store.products[0], store.products[2]];
    for (final product in products) {
      store.addToCart(product);
    }
    final bundle = store.checkoutCart(pickupStation: '南坪自提点');
    await _pumpMessages(tester, store);

    await tester.tap(find.text('车辆即将到站'));
    await tester.pumpAndSettle();
    expect(find.byType(CargoTrackingScreen), findsOneWidget);
    expect(find.text('HY20261203001'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('商品已装车'));
    await tester.pumpAndSettle();
    expect(find.byType(ShoppingOrderDetailScreen), findsOneWidget);
    expect(find.text('SC20261202006'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('订单已锁定'));
    await tester.pumpAndSettle();
    expect(find.byType(ShoppingOrderDetailScreen), findsOneWidget);
    expect(find.text(bundle.orderNo), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpMessages(WidgetTester tester, DemoStore store) async {
  final router = GoRouter(
    initialLocation: '/notifications',
    routes: [
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/parcel/:orderNo',
        builder: (_, state) =>
            CargoTrackingScreen(orderNo: state.pathParameters['orderNo']!),
      ),
      GoRoute(
        path: '/shopping-order/:orderNo',
        builder: (_, state) => ShoppingOrderDetailScreen(
          orderNo: state.pathParameters['orderNo']!,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [demoStoreProvider.overrideWith((ref) => store)],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
