import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/after_sales_screen.dart';
import 'package:unicgp/features/mall/presentation/shopping_orders_screen.dart';

void main() {
  test('after-sales requests preserve order state and prevent duplicates', () {
    final store = DemoStore();
    final order = store.productOrders.first;
    final first = store.submitAfterSales(
      orderNo: order.orderNo,
      reason: '坏果/腐损',
      description: '到货后发现部分商品腐损',
      imagePath: '/tmp/evidence.jpg',
    );
    final second = store.submitAfterSales(
      orderNo: order.orderNo,
      reason: '其他',
      description: '不应覆盖第一次申请',
    );

    expect(identical(first, second), isTrue);
    expect(store.afterSales.length, 1);
    expect(order.status, 1);
    expect(order.statusName, '配送中');
    expect(order.afterSalesStatus, '处理中');
    expect(store.notifications.first.orderNo, order.orderNo);
    expect(store.afterSalesFor(order.orderNo)?.imagePath, '/tmp/evidence.jpg');
  });

  testWidgets('after-sales validates, submits and opens the existing request', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/after-sales/SC20261202006',
      routes: [
        GoRoute(
          path: '/after-sales/:orderNo',
          builder: (_, state) =>
              AfterSalesScreen(orderNo: state.pathParameters['orderNo']!),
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
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.tap(find.text('提交售后申请'));
    await tester.pump();
    expect(find.text('请填写问题描述'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField),
      '到货后发现部分商品腐损',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.tap(find.text('提交售后申请'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('查看售后'));
    await tester.tap(find.text('查看售后'));
    await tester.pumpAndSettle();

    expect(find.text('售后详情'), findsOneWidget);
    expect(find.text('处理中'), findsOneWidget);
    expect(find.text('到货后发现部分商品腐损'), findsOneWidget);
    expect(
      tester.getSize(find.byType(AppHero)).width,
      tester.getSize(find.byType(Card)).width,
    );
    expect(tester.takeException(), isNull);
  });
}
