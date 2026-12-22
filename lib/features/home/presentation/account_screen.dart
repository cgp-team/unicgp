import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/home/data/home_repository.dart';
import 'package:unicgp/features/home/domain/home_models.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  String _maskedMobile(String? mobile) {
    if (mobile == null || mobile.length < 7) return mobile ?? '未提供';
    return '${mobile.substring(0, 3)}****${mobile.substring(mobile.length - 4)}';
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出当前账号？'),
        content: const Text('退出后仍可浏览首页和商城，个人资料与司机班次需要重新登录。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('退出登录'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
      if (context.mounted) context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(memberProfileProvider);
    final auth = ref.watch(authControllerProvider);
    final signedIn = auth.status == AuthStatus.authenticated;
    final isCustomer = auth.session?.role == AppRole.customer;
    final unread = ref.watch(demoStoreProvider).unreadCount;
    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(memberProfileProvider);
          try {
            await ref.read(memberProfileProvider.future);
          } on Object {
            // The profile section renders its own error state.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            ContentContainer(
              maxWidth: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  profile.when(
                    loading: () =>
                        const SizedBox(height: 108, child: LoadingView()),
                    error: (error, stack) => SizedBox(
                      height: 240,
                      child: MessageView(
                        icon: Icons.person_off_outlined,
                        title: '个人资料加载失败',
                        message: '请检查网络后重试。',
                        actionLabel: '重新加载',
                        onAction: () => ref.invalidate(memberProfileProvider),
                      ),
                    ),
                    data: (user) => user == null
                        ? const _GuestCard()
                        : _ProfileCard(
                            user: user,
                            maskedMobile: _maskedMobile(user.mobile),
                            canOpenProfile: isCustomer,
                          ),
                  ),
                  if (!signedIn) ...[
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      onPressed: () =>
                          context.push('/login?from=%2Faccount', extra: true),
                      icon: const Icon(Icons.login),
                      label: const Text('登录'),
                    ),
                  ],
                  if (signedIn) ...[
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () => _confirmLogout(context, ref),
                      icon: const Icon(Icons.logout),
                      label: const Text('退出登录'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppListGroup(
                      children: [
                        if (isCustomer) ...[
                          ListTile(
                            leading: const Icon(Icons.shopping_bag_outlined),
                            title: const Text('我的购物'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/orders'),
                          ),
                          ListTile(
                            leading: const Icon(Icons.shopping_cart_outlined),
                            title: const Text('购物车'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/cart'),
                          ),
                          ListTile(
                            leading: const Icon(Icons.favorite_outline),
                            title: const Text('我的收藏'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.go('/mall?favorites=1'),
                          ),
                        ],
                        ListTile(
                          leading: const Icon(Icons.notifications_outlined),
                          title: const Text('消息'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (unread > 0)
                                Text(
                                  '$unread 条未读',
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: () => context.push('/notifications'),
                        ),
                        if (isCustomer) ...[
                          ListTile(
                            leading: const Icon(Icons.location_on_outlined),
                            title: const Text('收货地址'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/addresses'),
                          ),
                          ListTile(
                            leading: const Icon(Icons.feedback_outlined),
                            title: const Text('意见反馈'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/feedback'),
                          ),
                          ListTile(
                            leading: const Icon(Icons.restaurant_menu_outlined),
                            title: const Text('偏好与推荐'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/preferences'),
                          ),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  const SectionTitle('应用'),
                  const SizedBox(height: AppSpacing.sm),
                  AppListGroup(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: const Text('寄件辅助'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/send'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.directions_bus_outlined),
                        title: const Text('公交线路'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/bus'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: const Text('设置'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/settings'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: const Text('关于'),
                        subtitle: const Text('乡邮智联 · 版本 0.1.1'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/about'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            _AccountAvatar(child: Icon(Icons.person_outline, size: 30)),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('尚未登录', style: TextStyle(fontSize: 20)),
                  SizedBox(height: 4),
                  Text('登录后管理个人资料、包裹和司机班次'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.maskedMobile,
    required this.canOpenProfile,
  });

  final MemberProfile user;
  final String maskedMobile;
  final bool canOpenProfile;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: canOpenProfile ? () => context.push('/profile') : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              _AccountAvatar(
                path: user.avatar,
                child: Text(
                  user.nickname.characters.firstOrNull ?? '客',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.nickname,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      maskedMobile,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({required this.child, this.path});

  final Widget child;
  final String? path;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 32,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
      child: path == null
          ? child
          : ClipOval(
              child: Image.file(
                File(path!),
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => child,
              ),
            ),
    );
  }
}
