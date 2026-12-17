import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/assistant/presentation/checkout_assistant.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/domain/product.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class BundleCheckoutScreen extends ConsumerStatefulWidget {
  const BundleCheckoutScreen({super.key});

  @override
  ConsumerState<BundleCheckoutScreen> createState() =>
      _BundleCheckoutScreenState();
}

class _BundleCheckoutScreenState extends ConsumerState<BundleCheckoutScreen> {
  final _budgetController = TextEditingController();
  String? _address;
  bool _submitting = false;
  int _servings = 3;

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _changeServings(int servings) {
    setState(() => _servings = servings);
    final store = ref.read(demoStoreProvider);
    for (final item in store.pendingBundleProducts) {
      final quantity =
          servings >= 6 && RegExp('蔬菜|鸡蛋').hasMatch(item.name) ? 2 : 1;
      store.updateBundleQuantity(item.id, quantity);
    }
  }

  void _submit() {
    if (_submitting) return;
    final store = ref.read(demoStoreProvider);
    if (store.pendingBundleProducts.length < 2) return;
    setState(() => _submitting = true);
    try {
      final order = store.placeProductBundle(
        store.pendingBundleProducts,
        _address!,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('组合订单已提交')),
      );
      context.pushReplacement('/shopping-order/${order.orderNo}');
    } on StateError {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('组合商品库存已变化，请重新选择')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    final items = store.pendingBundleProducts;
    if (items.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('组合订单')),
        body: MessageView(
          icon: Icons.playlist_add,
          title: '还没有组合清单',
          message: '从智能导购中选择家庭聚餐搭配。',
          actionLabel: '去选购',
          onAction: () => context.go('/mall'),
        ),
      );
    }
    _address ??=
        store.addresses.firstWhere((item) => item.isDefault).fullAddress;
    final subtotal = items.fold<double>(
      0,
      (sum, item) =>
          sum +
          (item.price?.toDouble() ?? 0) * store.pendingBundleQuantity(item),
    );
    final totalQuantity = items.fold<int>(
      0,
      (sum, item) => sum + store.pendingBundleQuantity(item),
    );
    final route = store.routeFor(items.first);
    final fee = route?.fee ?? 3;
    final saving = (totalQuantity - 1) * fee;
    final total = subtotal + fee;
    final budget = double.tryParse(_budgetController.text);
    return Scaffold(
      appBar: AppBar(title: const Text('确认组合订单')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 720),
        children: [
          AppHero(
            emphasized: false,
            leading: const AppStatusChip(
              '同线路合单',
              icon: Icons.playlist_add_check,
            ),
            title: '周末家庭聚餐',
            subtitle: '${items.length}款商品 · 共$totalQuantity件 · 合并配载',
          ),
          const SizedBox(height: 20),
          for (final item in items) ...[
            _BundleProductCard(
              product: item,
              quantity: store.pendingBundleQuantity(item),
              onChanged: (quantity) =>
                  store.updateBundleQuantity(item.id, quantity),
              onRemove: () => store.removeBundleProduct(item.id),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          Text('用餐人数', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 2, label: Text('2–3人')),
              ButtonSegment(value: 3, label: Text('3–5人')),
              ButtonSegment(value: 6, label: Text('6–8人')),
            ],
            selected: {_servings},
            onSelectionChanged: (selection) => _changeServings(selection.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _budgetController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: '预算（元，可选）'),
          ),
          const SizedBox(height: 20),
          CheckoutAssistant(itemCount: items.length, route: route),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _address,
            decoration: const InputDecoration(labelText: '收货地址或自提点'),
            items: [
              for (final item in store.addresses)
                DropdownMenuItem(
                  value: item.fullAddress,
                  child: Text(item.fullAddress),
                ),
            ],
            onChanged: (value) => setState(() => _address = value),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _PriceRow(label: '商品小计', value: subtotal),
                  _PriceRow(label: '合并运费', value: fee),
                  _PriceRow(label: '合单节省', value: -saving),
                  const Divider(height: 24),
                  _PriceRow(label: '合计', value: total, emphasized: true),
                ],
              ),
            ),
          ),
          if (budget != null && total > budget)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                '超出预算 ¥${(total - budget).toStringAsFixed(2)}，可减少数量或移除商品。',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _submitting || items.length < 2 ? null : _submit,
            icon: const Icon(Icons.check),
            label: const Text('提交组合订单'),
          ),
          if (items.length < 2)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('至少保留两款商品才能合并配载'),
            ),
        ],
      ),
    );
  }
}

class _BundleProductCard extends StatelessWidget {
  const _BundleProductCard({
    required this.product,
    required this.quantity,
    required this.onChanged,
    required this.onRemove,
  });

  final Product product;
  final int quantity;
  final ValueChanged<int> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child:
                      ProductImage(image: product.image, height: 64, width: 64),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name),
                      Text(
                        product.fromVillage ?? '产地直发',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                          '¥${product.price?.toStringAsFixed(2)} / ${product.unit ?? '件'}'),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('移除'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: '减少${product.name}数量',
                  onPressed:
                      quantity > 1 ? () => onChanged(quantity - 1) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                AppAnimatedSwitch(
                  child: Text('$quantity 件', key: ValueKey(quantity)),
                ),
                IconButton(
                  tooltip: '增加${product.name}数量',
                  onPressed: quantity < (product.stock ?? 0)
                      ? () => onChanged(quantity + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final double value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(
            '${value < 0 ? '-' : ''}¥${value.abs().toStringAsFixed(2)}',
            style: style,
          ),
        ],
      ),
    );
  }
}
