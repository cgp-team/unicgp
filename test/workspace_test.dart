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
import 'package:unicgp/features/commerce/presentation/farmer_product_edit_screen.dart';
import 'package:unicgp/features/commerce/presentation/farmer_workspace_screen.dart';
import 'package:unicgp/features/commerce/presentation/station_workspace_screen.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

import 'screens_test.dart' show host;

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
        find.text(testCase.$4 == AppRole.farmer ? '李师傅家庭农场' : '站点工作台'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('用户页'));
      await tester.pumpAndSettle();
      expect(find.text('我的'), findsOneWidget);
      await tester.tap(find.text('关于'));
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

  testWidgets('station route form saves endpoints and service date', (
    tester,
  ) async {
    final store = DemoStore(clock: () => DateTime(2026, 12, 18, 9));
    await tester.pumpWidget(
      host(
        const StationWorkspaceScreen(),
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('编辑JJ-NP'));
    await tester.pumpAndSettle();

    expect(find.text('起点站'), findsOneWidget);
    expect(find.text('终点站'), findsOneWidget);
    expect(find.text('指定班次日期（可选）'), findsOneWidget);
    await tester.tap(find.byType(TextFormField).at(2));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(DatePickerDialog))).pop();
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '江津区新服务站');
    await tester.enterText(fields.at(1), '南坪新自提点');
    final dateField = tester.widget<TextFormField>(fields.at(2));
    dateField.controller!.text = '2026-12-25';
    await tester.pump();
    final save = find.text('保存班次规则');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final route = store.deliveryRoutes.firstWhere((item) => item.id == 'JJ-NP');
    expect(route.origin, '江津区新服务站');
    expect(route.destination, '南坪新自提点');
    expect(route.serviceDate, '2026-12-25');
  });

  testWidgets('user pages provide logout while workspaces only link to them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final label in ['农户登录', '站点登录', '司机登录']) {
      final container = ProviderContainer(
        overrides: [
          sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
          demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const UniCgpApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(routerProvider).go('/login', extra: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(OutlinedButton, '退出登录'), findsNothing);
      await tester.tap(find.byTooltip('用户页'));
      await tester.pumpAndSettle();

      final button = find.widgetWithText(OutlinedButton, '退出登录');
      expect(button, findsOneWidget);
      await tester.scrollUntilVisible(button, 200);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('退出当前账号？'), findsOneWidget);

      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(container.read(authControllerProvider).status,
          AuthStatus.authenticated);

      await tester.scrollUntilVisible(button, 200);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '退出登录'));
      await tester.pumpAndSettle();
      expect(container.read(authControllerProvider).status,
          AuthStatus.unauthenticated);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    }
  });

  test('clipboard pickup text parser accepts complete pair only', () {
    final parsed = parsePickupCredentialText('自提码\nSC202612180003  XY379409');
    expect(parsed?.orderNo, 'SC202612180003');
    expect(parsed?.code, 'XY379409');
    expect(parsePickupCredentialText('SC202612180003'), isNull);
  });

  testWidgets(
      'farmer route dropdown is expanded and ellipsized without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(const FarmerProductEditScreen(productId: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login offers partner shortcut and account hints',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
        demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const UniCgpApp()),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/login', extra: true);
    await tester.pumpAndSettle();

    expect(find.text('合作农户登录'), findsOneWidget);
    expect(find.text('演示账号与密码'), findsOneWidget);
    await tester.tap(find.text('合作农户登录'));
    await tester.pumpAndSettle();
    expect(container.read(authControllerProvider).session?.userId, 5);
    expect(find.text('陈姐生态农场'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  testWidgets('switching farmer account resets workspace to product tab', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        sessionStorageProvider.overrideWithValue(MemorySessionStorage()),
        demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const UniCgpApp()),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/login', extra: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('农户登录'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('订单备货'));
    await tester.pumpAndSettle();
    expect(
      DefaultTabController.of(tester.element(find.byType(TabBar).first)).index,
      1,
    );

    await container
        .read(authControllerProvider.notifier)
        .passwordLogin(DemoAccounts.partnerMobile, DemoAccounts.password);
    await tester.pumpAndSettle();
    expect(
      DefaultTabController.of(tester.element(find.byType(TabBar).first)).index,
      0,
    );
    expect(find.text('陈姐生态农场'), findsOneWidget);
    expect(find.text('维护可售信息（演示）'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });
}
