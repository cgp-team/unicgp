import 'package:flutter/material.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/auth/data/auth_repository.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
              child: Text('掌上客货邮',
                  style: Theme.of(context).textTheme.headlineSmall)),
          const SizedBox(height: 4),
          const Center(child: Text('版本 0.1.0')),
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
                    '本版本使用内置数据。商品、车辆位置、订单与操作结果仅用于功能体验，不连接服务器，也不会产生真实业务。新产生的数据会在应用重启后重置。智能导购使用内置规则，语音识别调用设备系统能力，上新提醒仅发送到站内消息。',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.person_outline),
                  title: Text('客户账号'),
                  subtitle: Text('13800138000\n密码 123456'),
                ),
                Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.local_shipping_outlined),
                  title: Text('司机账号'),
                  subtitle: Text('13900139000\n密码 123456'),
                ),
                Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.sms_outlined),
                  title: Text('短信验证码'),
                  subtitle: Text(DemoAccounts.smsCode),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: '掌上客货邮',
              applicationVersion: '0.1.0',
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
