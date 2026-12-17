import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key});

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  late String _taste;
  late String _pickup;
  late bool _alerts;

  @override
  void initState() {
    super.initState();
    final store = ref.read(demoStoreProvider);
    _taste = store.tastePreference;
    _pickup = store.pickupLocation;
    _alerts = store.seasonalAlertsEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    final recommendations = store.seasonalProducts;
    return Scaffold(
      appBar: AppBar(title: const Text('偏好与推荐')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 680),
        children: [
          Text('口味偏好', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final taste in const ['时令新鲜', '清淡饮食', '香辣口味'])
                ChoiceChip(
                  label: Text(taste),
                  selected: _taste == taste,
                  onSelected: (_) => setState(() => _taste = taste),
                ),
            ],
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _pickup,
            decoration: const InputDecoration(labelText: '常用取货点'),
            items: const [
              DropdownMenuItem(value: '南坪自提点', child: Text('南坪自提点')),
              DropdownMenuItem(
                value: '重邮明志苑驿站',
                child: Text('重邮明志苑驿站'),
              ),
              DropdownMenuItem(value: '南山换乘站', child: Text('南山换乘站')),
            ],
            onChanged: (value) => setState(() => _pickup = value ?? _pickup),
          ),
          const SizedBox(height: 20),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: const Text('上新与预售提醒'),
              subtitle: const Text('有新推荐时发送到站内消息'),
              value: _alerts,
              onChanged: (value) => setState(() => _alerts = value),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              store.savePreferences(
                taste: _taste,
                pickup: _pickup,
                seasonalAlerts: _alerts,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('偏好已保存')),
              );
              if (context.canPop()) context.pop();
            },
            icon: const Icon(Icons.check),
            label: const Text('保存偏好'),
          ),
          const SizedBox(height: 28),
          Text('当前推荐', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final product in recommendations.take(3)) ...[
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ProductImage(
                    image: product.image,
                    height: 56,
                    width: 56,
                  ),
                ),
                title: Text(product.name),
                subtitle: Text(product.fromVillage ?? '产地直发'),
                trailing: Text('¥${product.price?.toStringAsFixed(2)}'),
                onTap: () => context.push('/product/${product.id}'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
