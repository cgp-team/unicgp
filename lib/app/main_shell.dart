import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/platform/harmony_tabs.dart';
import 'package:unicgp/core/platform/ios_native_tabs.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  final Set<int> _promptedTabs = {};
  bool _useNavigationRail = false;
  bool _useNativeIosTabs = false;

  @override
  void initState() {
    super.initState();
    HarmonyTabs.setOnSelected(_onNativeTab);
    IOSNativeTabs.setOnSelected(_onNativeTab);
    _prepareNativeTabs();
    _scheduleLoginPrompt();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncNativeTabs());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncNativeTabs();
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      _scheduleLoginPrompt();
      _syncNativeTabs();
    }
  }

  @override
  void dispose() {
    HarmonyTabs.clearOnSelected();
    HarmonyTabs.sync(visible: false, index: 0, dark: false);
    IOSNativeTabs.clearOnSelected();
    IOSNativeTabs.sync(visible: false, index: 0, dark: false);
    super.dispose();
  }

  void _onNativeTab(int index) {
    if (index == widget.navigationShell.currentIndex) return;
    widget.navigationShell.goBranch(index);
    _scheduleLoginPrompt(index);
  }

  Future<void> _prepareNativeTabs() async {
    final supported = await IOSNativeTabs.supported();
    if (!mounted || _useNativeIosTabs == supported) return;
    setState(() => _useNativeIosTabs = supported);
    _syncNativeTabs();
  }

  void _syncNativeTabs() {
    if (!mounted) return;
    HarmonyTabs.sync(
      visible: !_useNavigationRail,
      index: widget.navigationShell.currentIndex,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
    IOSNativeTabs.sync(
      visible: _useNativeIosTabs && !_useNavigationRail,
      index: widget.navigationShell.currentIndex,
      dark: Theme.of(context).brightness == Brightness.dark,
    );
  }

  void _scheduleLoginPrompt([int? tabIndex]) {
    final index = tabIndex ?? widget.navigationShell.currentIndex;
    if (index == 0 ||
        ref.read(authControllerProvider).status != AuthStatus.unauthenticated) {
      return;
    }
    if (!_promptedTabs.add(index)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.navigationShell.currentIndex != index) {
        _promptedTabs.remove(index);
        return;
      }
      _showLoginPrompt(index);
    });
  }

  Future<void> _showLoginPrompt(int index) async {
    final destination = switch (index) {
      1 => '/mall',
      2 => '/parcel',
      _ => '/account',
    };
    final title = switch (index) {
      1 => '登录后选购山货',
      2 => '登录后查询包裹',
      _ => '登录后查看我的信息',
    };
    final message = switch (index) {
      1 => '可以先自由浏览商品。登录后可下单，并查看订单与物流进度。',
      2 => '登录后可查看寄货、购物订单和完整物流进度。',
      _ => '登录后可管理个人资料、包裹和司机工作区。也可以先以游客身份使用公开服务。',
    };
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                context.push('/login?from=${Uri.encodeComponent(destination)}',
                    extra: true);
              },
              icon: const Icon(Icons.login),
              label: const Text('去登录'),
            ),
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const Text('暂不登录'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.status == AuthStatus.authenticated) _promptedTabs.clear();
      _scheduleLoginPrompt();
    });
    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = AppBreakpoints.isWide(context);
        if (_useNavigationRail != useRail) {
          _useNavigationRail = useRail;
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _syncNativeTabs());
        }
        return Scaffold(
          body: useRail
              ? Row(
                  children: [
                    SafeArea(
                      bottom: false,
                      child: NavigationRail(
                        minWidth: 88,
                        groupAlignment: -1,
                        labelType: NavigationRailLabelType.all,
                        selectedIndex: widget.navigationShell.currentIndex,
                        leading: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Tooltip(
                            message: '掌上客货邮',
                            child: Icon(
                              Icons.route,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        onDestinationSelected: (index) {
                          widget.navigationShell.goBranch(
                            index,
                            initialLocation:
                                index == widget.navigationShell.currentIndex,
                          );
                          _scheduleLoginPrompt(index);
                        },
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home),
                            label: Text('首页'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.storefront_outlined),
                            selectedIcon: Icon(Icons.storefront),
                            label: Text('商城'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.local_shipping_outlined),
                            selectedIcon: Icon(Icons.local_shipping),
                            label: Text('包裹'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.person_outline),
                            selectedIcon: Icon(Icons.person),
                            label: Text('我的'),
                          ),
                        ],
                      ),
                    ),
                    const VerticalDivider(),
                    Expanded(child: widget.navigationShell),
                  ],
                )
              : widget.navigationShell,
          bottomNavigationBar:
              useRail || _useNativeIosTabs || Platform.operatingSystem == 'ohos'
                  ? null
                  : NavigationBar(
                      selectedIndex: widget.navigationShell.currentIndex,
                      onDestinationSelected: (index) {
                        widget.navigationShell.goBranch(
                          index,
                          initialLocation:
                              index == widget.navigationShell.currentIndex,
                        );
                        _syncNativeTabs();
                        _scheduleLoginPrompt(index);
                      },
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home),
                          label: '首页',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.storefront_outlined),
                          selectedIcon: Icon(Icons.storefront),
                          label: '商城',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.local_shipping_outlined),
                          selectedIcon: Icon(Icons.local_shipping),
                          label: '包裹',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.person_outline),
                          selectedIcon: Icon(Icons.person),
                          label: '我的',
                        ),
                      ],
                    ),
        );
      },
    );
  }
}
