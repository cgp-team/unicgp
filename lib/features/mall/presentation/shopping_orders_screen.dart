import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/platform/harmony_dialogs.dart';
import 'package:unicgp/core/platform/system_share.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/tracking_timeline.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';
import 'package:unicgp/features/parcel/presentation/pickup_code.dart';

class ShoppingOrdersScreen extends ConsumerWidget {
  const ShoppingOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(demoStoreProvider).productOrders;
    return Scaffold(
      appBar: AppBar(title: const Text('我的购物')),
      body: orders.isEmpty
          ? const Center(child: Text('还没有购物订单'))
          : ListView.separated(
              padding: AppBreakpoints.contentPadding(context),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = orders[index];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ProductImage(
                          image: order.image, height: 64, width: 64),
                    ),
                    title: Text(order.productName),
                    subtitle: Text(
                        '${order.statusName} · ${order.quantity}件\n¥${order.amount.toStringAsFixed(2)}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push('/shopping-order/${order.orderNo}'),
                  ),
                );
              },
            ),
    );
  }
}

Future<void> _cancelOrder(
  BuildContext context,
  DemoStore store,
  String orderNo,
) async {
  final native = await HarmonyDialogs.confirm(
    title: '确认取消订单？',
    message: '取消后，本次订单占用的商品库存会恢复。',
    confirmLabel: '确认取消',
    cancelLabel: '暂不取消',
  );
  if (!context.mounted) return;
  final confirmed = native ??
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('确认取消订单？'),
          content: const Text('取消后，本次订单占用的商品库存会恢复。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('暂不取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('确认取消'),
            ),
          ],
        ),
      );
  if (confirmed != true || !context.mounted) return;
  store.cancelProductOrder(orderNo);
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('订单已取消，库存已恢复')),
  );
}

class ShoppingOrderDetailScreen extends ConsumerWidget {
  const ShoppingOrderDetailScreen({super.key, required this.orderNo});

  final String orderNo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final matches =
        store.productOrders.where((item) => item.orderNo == orderNo);
    if (matches.isEmpty) {
      return Scaffold(
          appBar: AppBar(), body: const Center(child: Text('订单不存在')));
    }
    final order = matches.first;
    return Scaffold(
      appBar: AppBar(
        title: Text(order.statusName),
        actions: [
          ShareTextButton(
            text: '掌上客货邮购物订单 ${order.orderNo}\n'
                '${order.productName} · ${order.statusName}\n'
                '${order.quantity}件 · ¥${order.amount.toStringAsFixed(2)}',
          ),
        ],
      ),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context),
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(order.orderNo,
                      style: Theme.of(context).textTheme.titleMedium)),
              IconButton(
                tooltip: '复制单号',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: order.orderNo));
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('单号已复制')));
                },
                icon: const Icon(Icons.copy_outlined),
              ),
            ],
          ),
          Card(
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ProductImage(image: order.image, height: 64, width: 64),
              ),
              title: Text(order.productName),
              subtitle: Text(
                  '${order.quantity}件 · ¥${order.amount.toStringAsFixed(2)}'),
            ),
          ),
          if (order.shippingFee > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '已含合并运费 ¥${order.shippingFee.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (order.bundleItems.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('组合清单', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    for (final item in order.bundleItems)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(item),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('收货地址'),
              subtitle: Text(order.address),
            ),
          ),
          const SizedBox(height: 24),
          Text('配送进度', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          TrackingTimeline(events: order.timeline),
          if (order.status == 0 || order.status == 1) ...[
            const SizedBox(height: 24),
            PickupCode(orderNo: order.orderNo),
          ],
          if (order.status >= 1 && order.status != 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton.icon(
                onPressed: () => context.push('/after-sales/${order.orderNo}'),
                icon: const Icon(Icons.support_agent),
                label: Text(order.afterSalesStatus == null ? '申请售后' : '查看售后'),
              ),
            ),
          if (order.status == 0)
            OutlinedButton(
              onPressed: () => _cancelOrder(context, store, order.orderNo),
              child: const Text('取消订单'),
            ),
        ],
      ),
    );
  }
}
