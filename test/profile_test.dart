import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/home/presentation/profile_screen.dart';

void main() {
  testWidgets('profile edits nickname and updates the local password', (
    tester,
  ) async {
    final store = DemoStore();
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        GoRoute(
          path: '/account',
          builder: (_, __) => const Scaffold(body: Text('账号页')),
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
    await tester.enterText(find.byType(TextFormField).first, '新的昵称');
    await tester.tap(find.text('保存资料'));
    await tester.pumpAndSettle();
    expect(store.customerProfile.nickname, '新的昵称');
    expect(find.text('账号页'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    router.go('/profile');
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(2), '123456');
    await tester.enterText(fields.at(3), '654321');
    await tester.enterText(fields.at(4), '654321');
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('更新密码'));
    await tester.tap(find.text('更新密码'));
    await tester.pumpAndSettle();

    expect(store.passwordFor(store.customerProfile.mobile!), '654321');
    expect(find.text('密码已更新'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
