import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/assistant/presentation/checkout_assistant.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String? _pickupStation;
  bool _submitting = false;

  Future<void> _reviewOrder() async {
    final store = ref.read(demoStoreProvider);
    if (_submitting || _pickupStation == null) return;
    final quote = store.quoteCart(pickupStation: _pickupStation!);
    if (quote.warnings.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('请确认配送提醒'),
          content: Text(quote.warnings.join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('返回修改'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('继续锁单'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    _submit();
  }

  void _submit() {
    if (_submitting || _pickupStation == null) return;
    setState(() => _submitting = true);
    try {
      final order = ref.read(demoStoreProvider).checkoutCart(
            pickupStation: _pickupStation!,
          );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('库存与班次已锁定，请完成演示支付')),
      );
      context.pushReplacement('/shopping-order/${order.orderNo}');
    } on StateError catch (error) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    if (store.cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('确认订单')),
        body: Center(
          child: MessageView(
            icon: Icons.shopping_cart_checkout,
            title: '还没有待结算商品',
            message: '先去购物车选择商品。',
            actionLabel: '返回购物车',
            onAction: () => context.push('/cart'),
          ),
        ),
      );
    }
    _pickupStation ??= store.pickupStations.contains(store.pickupLocation)
        ? store.pickupLocation
        : store.pickupStations.first;
    CommerceQuote? quote;
    Object? quoteError;
    try {
      quote = store.quoteCart(pickupStation: _pickupStation!);
    } on StateError catch (error) {
      quoteError = error.message;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('确认订单')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
        children: [
          AppHero(
            emphasized: false,
            leading:
                const AppStatusChip('统一结算', icon: Icons.shopping_bag_outlined),
            title: '${store.cartCount}件商品，一次核对',
            subtitle: '价格、库存、班次和运费均在提交时重新核验。',
          ),
          const SizedBox(height: 20),
          for (final item in quote?.items ?? const <PurchaseItem>[]) ...[
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ProductImage(image: item.image, width: 56, height: 56),
                ),
                title: Text(item.productName),
                subtitle: Text(
                    '${item.specification}\n${item.farmerName} · 批次 ${batchDisplayName(item.batchId)}'),
                isThreeLine: true,
                trailing: Text(
                    '×${item.quantity}\n¥${item.total.toStringAsFixed(2)}'),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _pickupStation,
            decoration: const InputDecoration(labelText: '自提点'),
            items: [
              for (final station in store.pickupStations)
                DropdownMenuItem(value: station, child: Text(station)),
            ],
            onChanged: (value) => setState(() => _pickupStation = value),
          ),
          const SizedBox(height: 20),
          if (quote != null) ...[
            CheckoutAssistant(quote: quote),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _PriceRow(label: '商品小计', value: quote.subtotal),
                    _PriceRow(label: '班次运费', value: quote.shippingFee),
                    const Divider(height: 24),
                    _PriceRow(
                        label: '合计', value: quote.total, emphasized: true),
                  ],
                ),
              ),
            ),
          ] else
            Card(
              child: ListTile(
                leading: Icon(Icons.warning_amber,
                    color: Theme.of(context).colorScheme.error),
                title: const Text('当前商品暂不能结算'),
                subtitle: Text(quoteError.toString()),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _submitting || quote == null ? null : _reviewOrder,
            icon: const Icon(Icons.lock_outline),
            label: Text(_submitting ? '正在核验…' : '锁定库存并生成待支付订单'),
          ),
          const SizedBox(height: 8),
          Text(
            '下一步为演示支付，不会发起真实扣款。',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow(
      {required this.label, required this.value, this.emphasized = false});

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
          Text('¥${value.toStringAsFixed(2)}', style: style),
        ],
      ),
    );
  }
}
