import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _switchRole(
    BuildContext context,
    WidgetRef ref,
    String mobile,
  ) async {
    final store = ref.read(demoStoreProvider);
    await ref.read(authControllerProvider.notifier).passwordLogin(
          mobile,
          store.passwordFor(mobile),
        );
    if (!context.mounted) return;
    final role = ref.read(authControllerProvider).session?.role;
    context.go(switch (role) {
      AppRole.driver => '/driver',
      AppRole.farmer => '/farmer',
      AppRole.station => '/station',
      _ => '/home',
    });
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('重置演示数据？'),
        content: const Text('将清除本机保存的资料、偏好、收藏、最近查询和寄件草稿。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('重置'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final role = ref.read(authControllerProvider).session?.role;
    final cleared = await ref.read(demoStoreProvider).clearLocalDemoData();
    if (!context.mounted) return;
    if (!cleared) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('本机数据未能清除，请重试')),
      );
      return;
    }
    ref.invalidate(demoStoreProvider);
    ref.invalidate(authRepositoryProvider);
    context.go(switch (role) {
      AppRole.driver => '/driver',
      AppRole.farmer => '/farmer',
      AppRole.station => '/station',
      _ => '/home',
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final store = ref.watch(demoStoreProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('关于')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 640),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(Icons.route, color: colors.onPrimary, size: 38),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '乡邮智联',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 4),
          const Center(child: Text('版本 0.1.1')),
          const SizedBox(height: AppSpacing.xl),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('演示版', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  const Text(
                    '本版本使用内置演示数据，不连接真实交易后端。商品、购物车、订单、库存占用、退款和履约状态保存在本机，可在下方清除。支付与退款均为演示，不发生真实资金变动；班次与线路未接入运营方。智能导购使用本地规则，语音识别调用设备系统能力，提醒仅发送到站内消息。',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('客户账号'),
                  subtitle: Text(
                    '${DemoAccounts.customerMobile}\n密码 ${store.passwordFor(DemoAccounts.customerMobile)}',
                  ),
                  trailing: const Icon(Icons.switch_account_outlined),
                  onTap: () =>
                      _switchRole(context, ref, DemoAccounts.customerMobile),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.local_shipping_outlined),
                  title: const Text('司机账号'),
                  subtitle: Text(
                    '${DemoAccounts.driverMobile}\n密码 ${store.passwordFor(DemoAccounts.driverMobile)}',
                  ),
                  trailing: const Icon(Icons.switch_account_outlined),
                  onTap: () =>
                      _switchRole(context, ref, DemoAccounts.driverMobile),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.agriculture_outlined),
                  title: const Text('农户账号'),
                  subtitle: Text(
                    '${DemoAccounts.farmerMobile}\n密码 ${store.passwordFor(DemoAccounts.farmerMobile)}',
                  ),
                  trailing: const Icon(Icons.switch_account_outlined),
                  onTap: () =>
                      _switchRole(context, ref, DemoAccounts.farmerMobile),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('站点账号'),
                  subtitle: Text(
                    '${DemoAccounts.stationMobile}\n密码 ${store.passwordFor(DemoAccounts.stationMobile)}',
                  ),
                  trailing: const Icon(Icons.switch_account_outlined),
                  onTap: () =>
                      _switchRole(context, ref, DemoAccounts.stationMobile),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.diversity_1_outlined),
                  title: const Text('合作农户账号'),
                  subtitle: Text(
                    '${DemoAccounts.partnerMobile}\n密码 ${store.passwordFor(DemoAccounts.partnerMobile)}',
                  ),
                  trailing: const Icon(Icons.switch_account_outlined),
                  onTap: () =>
                      _switchRole(context, ref, DemoAccounts.partnerMobile),
                ),
                const Divider(indent: 56),
                const ListTile(
                  leading: Icon(Icons.sms_outlined),
                  title: Text('短信验证码'),
                  subtitle: Text(DemoAccounts.smsCode),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restart_alt),
              title: const Text('重置演示数据'),
              subtitle: const Text('清除本机保存的资料、偏好、收藏、查询和草稿'),
              onTap: () => _reset(context, ref),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: '乡邮智联',
              applicationVersion: '0.1.1',
              applicationLegalese: _photoCredits,
            ),
            icon: const Icon(Icons.description_outlined),
            label: const Text('开源许可'),
          ),
        ],
      ),
    );
  }
}

const _photoCredits = '''
商品实拍素材（Wikimedia Commons）

鸡蛋：Krzysztof Golik / CC BY-SA 4.0
茶叶：AntanO / CC BY-SA 4.0
红薯粉：Fumikas Sagisavas / CC0 1.0
核桃：Ivar Leidus / CC BY-SA 4.0
脆李：Iwai-Dialax / CC BY 4.0
蔬菜：National Cancer Institute / Public Domain
莲蓬（绿叶）：Norbert Nagel / CC BY-SA 4.0
莲蓬（荷塘）：Ushani Thennakoon / CC BY-SA 4.0

素材名称与原始页面见 assets/ASSET_SOURCES.md。
CC BY-SA 4.0：https://creativecommons.org/licenses/by-sa/4.0/
CC BY 4.0：https://creativecommons.org/licenses/by/4.0/
CC0 1.0：https://creativecommons.org/publicdomain/zero/1.0/
''';
