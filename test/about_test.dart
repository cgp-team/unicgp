import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_store.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/home/presentation/about_screen.dart';

import 'session_store_test.dart' show MemorySessionStorage;

void main() {
  testWidgets('about switches roles and resets only confirmed local data', (
    tester,
  ) async {
    final storage = MemoryDemoStorage();
    final sessionStorage = MemorySessionStorage();
    final router = GoRouter(
      initialLocation: '/about',
      routes: [
        GoRoute(path: '/about', builder: (_, __) => const AboutScreen()),
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(body: Text('客户首页')),
        ),
        GoRoute(
          path: '/driver',
          builder: (_, __) => const Scaffold(body: Text('司机工作台')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        demoStorageProvider.overrideWithValue(storage),
        sessionStorageProvider.overrideWithValue(sessionStorage),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('客户账号'));
    await tester.pumpAndSettle();
    expect(find.text('客户首页'), findsOneWidget);
    expect(_session(tester)?.role, AppRole.customer);

    router.go('/about');
    await tester.pumpAndSettle();
    await tester.tap(find.text('司机账号'));
    await tester.pumpAndSettle();
    expect(find.text('司机工作台'), findsOneWidget);
    expect(_session(tester)?.role, AppRole.driver);
    final store = container.read(demoStoreProvider);
    store.toggleFavorite(1);
    await store.saveSendDraft({'cargo': '待清理的草稿'});

    router.go('/about');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('重置演示数据'), 160);
    await tester.tap(find.text('重置演示数据'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(storage.values, isNotEmpty);

    await tester.scrollUntilVisible(find.text('重置演示数据'), 160);
    await tester.tap(find.text('重置演示数据'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('重置').last);
    await tester.pumpAndSettle();
    expect(storage.values, isEmpty);
    expect(find.text('司机工作台'), findsOneWidget);
    expect(_session(tester)?.role, AppRole.driver);
    final resetStore = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold)),
    ).read(demoStoreProvider);
    expect(resetStore.favoriteProductIds, {2, 5});
    expect(resetStore.sendDraft, isNull);
    expect(resetStore.passwordFor(DemoAccounts.customerMobile), '123456');
    expect(tester.takeException(), isNull);
  });
}

AuthSession? _session(WidgetTester tester) {
  return ProviderScope.containerOf(
    tester.element(find.byType(Navigator).first),
  ).read(authControllerProvider).session;
}
