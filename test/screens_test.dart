import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/session/session_storage.dart';
import 'package:unicgp/core/session/session_store.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/address/presentation/addresses_screen.dart';
import 'package:unicgp/features/feedback/presentation/feedback_screen.dart';
import 'package:unicgp/features/notification/presentation/notifications_screen.dart';
import 'package:unicgp/features/auth/presentation/login_screen.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/driver/data/driver_repository.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';
import 'package:unicgp/features/driver/presentation/driver_workspace_screen.dart';
import 'package:unicgp/features/home/data/home_repository.dart';
import 'package:unicgp/features/home/domain/home_models.dart';
import 'package:unicgp/features/home/presentation/home_screen.dart';
import 'package:unicgp/features/home/presentation/account_screen.dart';
import 'package:unicgp/features/mall/domain/product.dart';
import 'package:unicgp/features/mall/presentation/mall_screen.dart';
import 'package:unicgp/features/mall/presentation/product_detail_screen.dart';

Widget host(
  Widget child, {
  List<Override> overrides = const [],
  ThemeData? theme,
  double textScale = 1,
  bool disableAnimations = false,
}) {
  return ProviderScope(
    overrides: [
      demoStorageProvider.overrideWithValue(MemoryDemoStorage()),
      ...overrides,
    ],
    child: MaterialApp(
      theme: theme ?? AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
      home: child,
    ),
  );
}

void main() {
  testWidgets('login shows field validation instead of sending bad input', (
    tester,
  ) async {
    await tester.pumpWidget(host(const LoginScreen()));
    final logo = find
        .ancestor(
          of: find.byIcon(Icons.route),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(logo), const Size(64, 64));

    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pump();

    expect(find.text('请输入 11 位手机号码'), findsWidgets);
    expect(find.text('密码长度应为 4–16 位'), findsOneWidget);
  });

  testWidgets('home distinguishes a real empty notice list', (tester) async {
    await tester.pumpWidget(
      host(
        const HomeScreen(),
        overrides: [
          memberProfileProvider.overrideWith(
            (ref) async => const MemberProfile(
              id: 1,
              nickname: '测试用户',
              avatar: null,
              mobile: '13800138000',
            ),
          ),
          noticesProvider.overrideWith((ref) async => <Notice>[]),
          driverAccessProvider.overrideWith((ref) async => null),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('乡邮智联'), findsOneWidget);
    expect(find.text('暂无平台公告'), findsOneWidget);
    expect(find.text('动态暂时加载失败'), findsNothing);
  });

  testWidgets('mall renders public products without requiring a session', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const MallScreen(),
        overrides: [
          demoStoreProvider.overrideWith((ref) {
            final store = DemoStore();
            store.products = const [
              Product(
                id: 1,
                name: '高山茶叶',
                fromVillage: '云山村',
                price: 28.5,
                unit: '盒',
                stock: 6,
              ),
            ];
            return store;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('高山茶叶'), findsOneWidget);
    expect(find.text('云山村'), findsOneWidget);
    expect(find.text('¥28.50'), findsOneWidget);
    expect(find.text('/ 盒'), findsOneWidget);
    expect(find.text('仅剩 6 件'), findsOneWidget);
  });

  testWidgets('driver workspace renders shifts and available actions', (
    tester,
  ) async {
    const profile = DriverProfile(
      driverId: 2,
      name: '王师傅',
      plateNo: '渝A12345',
      cargoCapacity: 20,
    );
    const shift = DriverShift(
      shiftId: 3,
      shiftCode: 'S-01',
      routeName: '中心站—村口站',
      plannedDepartureTime: '08:30:00',
      status: 0,
      statusName: '未发车',
      stops: [
        DriverStop(stationId: 4, stationName: '中心站', sequenceNo: 1),
        DriverStop(stationId: 5, stationName: '村口站', sequenceNo: 2),
      ],
    );
    await tester.pumpWidget(
      host(
        const DriverWorkspaceScreen(),
        overrides: [
          driverWorkspaceProvider.overrideWith(
            (ref) async => const DriverWorkspace(
              profile: profile,
              shifts: [shift],
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('王师傅'), findsOneWidget);
    expect(find.text('中心站—村口站'), findsOneWidget);
    expect(find.text('08:30'), findsOneWidget);
    expect(find.text('中心站'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();
    expect(find.text('发车'), findsWidgets);
  });

  testWidgets('mall search and favorite filters update the products', (
    tester,
  ) async {
    await tester.pumpWidget(host(const MallScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '缙云');
    await tester.pumpAndSettle();
    expect(find.text('缙云高山茶'), findsOneWidget);
    expect(find.text('土鸡蛋30枚装'), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('只看收藏'));
    await tester.pumpAndSettle();
    expect(find.text('缙云高山茶'), findsOneWidget);
    expect(find.text('土鸡蛋30枚装'), findsOneWidget);
    expect(find.text('高山脆李'), findsNothing);

    final eggCard = find.ancestor(
      of: find.text('土鸡蛋30枚装'),
      matching: find.byType(Card),
    );
    await tester.tap(find.descendant(
      of: eggCard,
      matching: find.byTooltip('取消收藏'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('土鸡蛋30枚装'), findsNothing);
    expect(find.text('缙云高山茶'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product details support dark large text and reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(host(
      const ProductDetailScreen(productId: 1),
      theme: AppTheme.dark(),
      textScale: 1.35,
      disableAnimations: true,
    ));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);
    expect(find.text('去结算'), findsOneWidget);

    await tester.tap(find.byTooltip('收藏'));
    await tester.pump();
    final iconAnimation = tester.widget<AnimatedSwitcher>(find.ancestor(
      of: find.byIcon(Icons.favorite),
      matching: find.byType(AnimatedSwitcher),
    ));
    expect(iconAnimation.duration, Duration.zero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product photo preview opens and closes', (tester) async {
    await tester.pumpWidget(host(const ProductDetailScreen(productId: 1)));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ListView)).height, greaterThan(0));
    await tester.tap(find.bySemanticsLabel('放大商品图片'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭大图'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭大图'));
    await tester.pumpAndSettle();
    expect(find.text('商品介绍'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'wide product details keep the image and purchase controls usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const ProductDetailScreen(productId: 1)));
    await tester.pumpAndSettle();

    final productImage = find.byWidgetPredicate(
      (widget) => widget is Hero && widget.tag == 'product-image-1',
    );
    expect(tester.getSize(productImage).width, lessThan(600));
    expect(find.byIcon(Icons.add_circle_outline), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.text('¥136.00'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('放大商品图片'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭大图'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mall product cards tolerate larger text', (tester) async {
    tester.view.physicalSize = const Size(500, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const MallScreen(), textScale: 1.35));
    await tester.pumpAndSettle();

    expect(find.text('高山脆李'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('product details open traceability from the fixed entry', (
    tester,
  ) async {
    await tester.pumpWidget(host(const ProductDetailScreen(productId: 1)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('查看溯源'));
    await tester.pumpAndSettle();

    expect(find.text('产地溯源'), findsOneWidget);
    expect(find.text('云山村合作农户'), findsOneWidget);
    expect(find.text('问商品'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('address editor validates and saves a complete address', (
    tester,
  ) async {
    await tester.pumpWidget(host(const AddressesScreen()));
    await tester.tap(find.text('新增地址'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存地址'));
    await tester.pump();

    expect(find.text('请填写收货人'), findsOneWidget);
    expect(find.text('请输入 11 位手机号码'), findsOneWidget);
    expect(find.text('请填写详细地址'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '陈雨');
    await tester.enterText(fields.at(1), '13612345678');
    await tester.enterText(fields.at(3), '测试路 1 号');
    await tester.tap(find.text('保存地址'));
    await tester.pumpAndSettle();

    final store = ProviderScope.containerOf(
      tester.element(find.byType(AddressesScreen)),
    ).read(demoStoreProvider);
    expect(store.addresses.length, 3);
    expect(find.text('地址已保存'), findsOneWidget);
    expect(find.textContaining('测试路 1 号'), findsOneWidget);
  });

  testWidgets('feedback disables empty input and confirms submission', (
    tester,
  ) async {
    await tester.pumpWidget(host(const FeedbackScreen()));
    var button = tester.widget<FilledButton>(
      find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(button.onPressed, isNull);

    await tester.enterText(find.byType(TextField), '希望保留到站提醒');
    await tester.pump();
    button = tester.widget<FilledButton>(
      find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(button.onPressed, isNotNull);
    await tester.tap(find.text('提交'));
    await tester.pumpAndSettle();

    expect(find.text('反馈已提交'), findsOneWidget);
    final store = ProviderScope.containerOf(
      tester.element(find.byType(FeedbackScreen)),
    ).read(demoStoreProvider);
    expect(store.feedback.first.content, '希望保留到站提醒');
    final newCard = find.ancestor(
      of: find.text('希望保留到站提醒'),
      matching: find.byType(Card),
    );
    final existingCard = find.ancestor(
      of: find.text('希望增加到站前提醒。'),
      matching: find.byType(Card),
    );
    expect(
      tester.getSize(newCard).width,
      tester.getSize(existingCard).width,
    );
  });

  testWidgets('notifications disable mark-all after everything is read', (
    tester,
  ) async {
    await tester.pumpWidget(host(const NotificationsScreen()));
    await tester.tap(find.text('全部已读'));
    await tester.pumpAndSettle();

    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '全部已读'),
    );
    expect(button.onPressed, isNull);
    expect(find.text('已全部标为已读'), findsOneWidget);
  });

  testWidgets('user page logout can be cancelled without changing session', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sessionStore = SessionStore(_MemorySessionStorage());
    final auth = AuthController(AuthRepository(), sessionStore);
    await auth.passwordLogin(DemoAccounts.driverMobile, DemoAccounts.password);
    await tester.pumpWidget(
      host(
        const AccountScreen(),
        overrides: [authControllerProvider.overrideWith((ref) => auth)],
      ),
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(OutlinedButton, '退出登录');
    await tester.scrollUntilVisible(button, 200);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('退出当前账号？'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(auth.state.status, AuthStatus.authenticated);
    expect(sessionStore.session?.role.name, 'driver');
  });

  testWidgets('driver shift actions show confirmation and update state', (
    tester,
  ) async {
    await tester.pumpWidget(host(const DriverWorkspaceScreen()));
    await tester.pumpAndSettle();
    final store = ProviderScope.containerOf(
      tester.element(find.byType(DriverWorkspaceScreen)),
    ).read(demoStoreProvider);

    await tester.tap(find.text('发车').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(store.shifts.first.status, 1);
    expect(find.text('竹林乡服务站'), findsOneWidget);
    expect(find.text('完成班次'), findsOneWidget);

    await tester.tap(find.text('完成班次'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('确认完成本次班次？'), findsOneWidget);
    await tester.tap(find.text('再检查一下'));
    await tester.pumpAndSettle();
    expect(store.shifts.first.status, 1);

    await tester.tap(find.text('完成班次'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认完成'));
    await tester.pumpAndSettle();
    expect(store.shifts.first.status, 2);
    expect(tester.takeException(), isNull);
  });
}

class _MemorySessionStorage implements SessionStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async => value = null;
}
