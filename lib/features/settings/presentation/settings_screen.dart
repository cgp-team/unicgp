import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/platform/harmony_control.dart';
import 'package:unicgp/core/platform/harmony_intents.dart';
import 'package:unicgp/core/platform/harmony_live_view_data.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/core/settings/app_settings.dart';
import 'package:unicgp/core/widgets/responsive.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _changingLiveView = false;

  Future<void> _changeLiveView(bool enabled) async {
    if (_changingLiveView) return;
    setState(() => _changingLiveView = true);
    final store = ref.read(demoStoreProvider);
    final role = ref.read(authControllerProvider).session?.role;
    final result = await HarmonyIntents.syncLiveView(
      enabled,
      harmonyLiveViewData(store, role) ?? const {'id': 0},
    );
    if (!mounted) return;
    ref.read(appSettingsProvider.notifier).setLiveViewEnabled(result.enabled);
    setState(() => _changingLiveView = false);
    if (result.message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.message!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(appSettingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ContentContainer(
            maxWidth: 760,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('外观', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('跟随系统'),
                        icon: Icon(Icons.settings_suggest_outlined)),
                    ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('浅色'),
                        icon: Icon(Icons.light_mode_outlined)),
                    ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('深色'),
                        icon: Icon(Icons.dark_mode_outlined)),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selection) =>
                      controller.setThemeMode(selection.first),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Platform.operatingSystem == 'ohos'
                      ? HarmonyControl(
                          key: ValueKey('large-text-${settings.largeText}'),
                          kind: 'toggle',
                          label: '大字模式',
                          value: settings.largeText,
                          onChanged: controller.setLargeText,
                        )
                      : SwitchListTile(
                          secondary: const Icon(Icons.text_increase),
                          title: const Text('大字模式'),
                          value: settings.largeText,
                          onChanged: controller.setLargeText,
                        ),
                ),
                if (Platform.operatingSystem == 'ohos') ...[
                  const SizedBox(height: 24),
                  Text('出行服务', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Card(
                    child: SwitchListTile(
                      secondary: const Icon(Icons.move_to_inbox_outlined),
                      title: const Text('运单实况'),
                      subtitle: const Text('在系统界面查看进行中的运输状态'),
                      value: settings.liveViewEnabled,
                      onChanged: _changingLiveView ? null : _changeLiveView,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
