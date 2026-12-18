import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/app/app.dart';
import 'package:unicgp/app/router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_storage.dart';
import 'package:unicgp/core/session/session_store.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/commerce/presentation/farmer_workspace_screen.dart';
import 'package:unicgp/features/commerce/presentation/station_workspace_screen.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class MemorySessionStorage implements SessionStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}

void main() {
  test('fixed accounts include farmer station and partner roles', () async {
    const repository = AuthRepository();
    final farmer = await repository.passwordLogin(
      DemoAccounts.farmerMobile,
      DemoAccounts.password,
    );
    final station = await repository.passwordLogin(
      DemoAccounts.stationMobile,
      DemoAccounts.password,
    );
    final partner = await repository.passwordLogin(
      DemoAccounts.partnerMobile,
      DemoAccounts.password,
    );

    expect(farmer.role, AppRole.farmer);
    expect(farmer.userId, 3);
    expect(station.role, AppRole.station);
    expect(station.userId, 4);
    expect(partner.role, AppRole.farmer);
    expect(partner.userId, 5);
  });

  testWidgets('farmer and station login enter their workspaces',
      (tester) async {
    for (final testCase in [
      (DemoAccounts.farmerMobile, '农户登录', '/farmer', AppRole.farmer),
      (DemoAccounts.stationMobile, '站点登录', '/station', AppRole.station),
    ]) {
      final container = ProviderContainer(
        overrides: [
          sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
          demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
            container: container, child: const UniCgpApp()),
      );
      await tester.pumpAndSettle();
      container.read(routerProvider).go('/login', extra: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text(testCase.$2));
      await tester.pumpAndSettle();

      expect(container.read(authControllerProvider).session?.role, testCase.$4);
      expect(
        container.read(routerProvider).routeInformationProvider.value.uri.path,
        testCase.$3,
      );
      expect(
        find.text(testCase.$4 == AppRole.farmer ? '农户工作台' : '站点工作台'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('账号与演示数据'));
      await tester.pumpAndSettle();
      expect(find.text('演示版'), findsOneWidget);
    }
  });

  test('farmer edits only owned products and preserves other variants', () {
    final store = DemoStore();
    final product = store.saveFarmerProduct(
      farmerId: 3,
      productId: 13,
      variantId: 'v13-500',
      name: '江津现采莲蓬',
      origin: '江津区',
      specification: '500克精选装',
      price: 22.5,
      unit: '份',
      stock: 20,
      routeId: 'JJ-NP',
      batchId: 'JJ-LP-001',
      batchLabel: '精选采摘批次（演示）',
    );

    expect(product.variantById('v13-500')?.price, 22.5);
    expect(product.variantById('v13-500')?.stock, 20);
    expect(product.variantById('v13-1000')?.price, 36.9);
    expect(product.variantById('v13-1000')?.stock, 12);
    expect(
      () => store.saveFarmerProduct(
        farmerId: 5,
        productId: 13,
        name: '越权商品',
        origin: '测试产地',
        specification: '1份',
        price: 10,
        unit: '份',
        stock: 1,
        routeId: 'JJ-NP',
        batchId: 'B-OTHER',
        batchLabel: '其他农户批次',
      ),
      throwsStateError,
    );

    final created = store.saveFarmerProduct(
      farmerId: 3,
      name: '测试鲜货',
      origin: '江津区',
      specification: '500克 / 份',
      price: 19.9,
      unit: '份',
      stock: 10,
      routeId: 'JJ-NP',
      batchId: 'B-NEW-001',
      batchLabel: '新采摘批次（演示）',
    );
    expect(store.products.any((item) => item.id == created.id), isTrue);
    expect(created.stock, 10);
    expect(created.farmerId, 3);
  });

  testWidgets('farmer prepares and station completes pickup end to end', (
    tester,
  ) async {
    final store = DemoStore(clock: () => DateTime(2026, 12, 17, 9));
    store.addToCart(
      store.products.singleWhere((item) => item.id == 13),
      variantId: 'v13-500',
      quantity: 2,
    );
    final order = store.checkoutCart(pickupStation: '南坪自提点');
    final suborder = order.farmerSuborders.single;
    expect(
      store.farmerOrderAction(
        farmerId: 3,
        orderNo: order.orderNo,
        suborderId: suborder.id,
        action: 'accept',
      ),
      isFalse,
    );
    store.payProductOrder(order.orderNo);

    final router = GoRouter(
      initialLocation: '/farmer',
      routes: [
        GoRoute(
            path: '/farmer', builder: (_, __) => const FarmerWorkspaceScreen()),
        GoRoute(
            path: '/station',
            builder: (_, __) => const StationWorkspaceScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
        child:
            MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(TabBar),
      matching: find.text('订单备货'),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认接单'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('备货完成'));
    await tester.pumpAndSettle();
    expect(order.statusName, '待交接');

    router.go('/station');
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(TabBar),
      matching: find.text('交接与到站'),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认交接'));
    await tester.pumpAndSettle();
    expect(order.statusName, '运输中');
    await tester.tap(find.text('确认到站并通知买家'));
    await tester.pumpAndSettle();
    expect(order.statusName, '待自提');
    expect(order.pickup, isNotNull);

    await tester.tap(find.descendant(
      of: find.byType(TabBar),
      matching: find.text('自提核销'),
    ));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), order.orderNo);
    await tester.enterText(fields.at(1), order.pickup!.code);
    await tester.tap(find.text('核销自提'));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(order.statusName, '已完成');
    expect(order.pickup?.redeemedAt, isNotNull);
    expect(find.text('订单号或核验码无效、已过期或已使用'), findsNothing);
    expect(
        store.productOrders.where((item) => item.statusName == '待自提'), isEmpty);
    expect(tester.takeException(), isNull);
  });
}
