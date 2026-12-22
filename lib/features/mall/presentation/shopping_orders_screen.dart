import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/platform/harmony_dialogs.dart';
import 'package:unicgp/core/platform/system_share.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/tracking_timeline.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/driver/presentation/order_evidence_card.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';
import 'package:unicgp/features/parcel/presentation/pickup_code.dart';

class ShoppingOrdersScreen extends ConsumerWidget {
  const ShoppingOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(demoStoreProvider).productOrders;
    return Scaffold(
      appBar: AppBar(title: const Text('购物订单')),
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
                      '${order.statusName} · ¥${order.amount.toStringAsFixed(2)}\n'
                      '${order.quantity}件 · ${order.pickupStation ?? order.address}',
                    ),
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
    message: '取消后，库存与班次占用会释放；已演示支付的订单会标记为演示退款。',
    confirmLabel: '确认取消',
    cancelLabel: '暂不取消',
  );
  if (!context.mounted) return;
  final confirmed = native ??
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('确认取消订单？'),
          content: const Text('取消后，库存与班次占用会释放；已演示支付的订单会标记为演示退款。'),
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
    const SnackBar(content: Text('订单已取消，库存与班次占用已释放')),
  );
}

class ShoppingOrderDetailScreen extends ConsumerWidget {
  const ShoppingOrderDetailScreen({super.key, required this.orderNo});

  final String orderNo;

  void _pay(BuildContext context, DemoStore store) {
    try {
      store.payProductOrder(orderNo);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('演示支付已完成，未发生真实扣款')),
      );
    } on StateError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final matches =
        store.productOrders.where((item) => item.orderNo == orderNo);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('订单不存在')),
      );
    }
    final order = matches.first;
    final refund = store.refundFor(orderNo);
    return Scaffold(
      appBar: AppBar(
        title: Text(order.statusName),
        actions: [
          ShareTextButton(
            text: '乡邮智联购物订单 ${order.orderNo}\n'
                '${order.productName} · ${order.statusName}\n'
                '${order.quantity}件 · ¥${order.amount.toStringAsFixed(2)}',
          ),
        ],
      ),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(order.orderNo,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              IconButton(
                tooltip: '复制单号',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: order.orderNo));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('单号已复制')),
                  );
                },
                icon: const Icon(Icons.copy_outlined),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              AppStatusChip(order.statusName,
                  icon: Icons.shopping_bag_outlined),
              AppStatusChip(order.paymentStatus, icon: Icons.payments_outlined),
            ],
          ),
          const SizedBox(height: 16),
          for (final item in order.items)
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ProductImage(image: item.image, height: 56, width: 56),
                ),
                title: Text(item.productName),
                subtitle: Text(
                    '${item.specification}\n${item.farmerName} · ${batchDisplayName(item.batchId)}'),
                isThreeLine: true,
                trailing: Text(
                    '×${item.quantity}\n¥${item.total.toStringAsFixed(2)}'),
              ),
            ),
          if (order.items.isEmpty)
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child:
                      ProductImage(image: order.image, height: 56, width: 56),
                ),
                title: Text(order.productName),
                subtitle: Text(
                    '${order.quantity}件 · ¥${order.amount.toStringAsFixed(2)}'),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _PriceRow(
                      label: '商品小计', value: order.amount - order.shippingFee),
                  _PriceRow(label: '班次运费', value: order.shippingFee),
                  const Divider(height: 20),
                  _PriceRow(label: '合计', value: order.amount, emphasized: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final shipment in order.shipments) ...[
            _ShipmentCard(shipment: shipment),
            const SizedBox(height: 8),
          ],
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('自提点'),
              subtitle: Text(order.pickupStation ?? order.address),
            ),
          ),
          if (refund != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.support_agent),
                title: Text('${refund.reason} · ${refund.status}'),
                subtitle: Text(
                  '申请金额 ¥${refund.amount.toStringAsFixed(2)}（演示）'
                  '${refund.resolutionNote?.isNotEmpty == true ? '\n${refund.resolutionNote}' : ''}',
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text('配送进度', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          TrackingTimeline(events: order.timeline),
          if (order.loadingEvidence != null) ...[
            const SizedBox(height: 16),
            OrderEvidenceCard(
              title: '装车凭证',
              evidence: order.loadingEvidence!,
              heroTag: 'shopping-loading-${order.orderNo}',
            ),
          ],
          if (order.deliveryEvidence != null) ...[
            const SizedBox(height: 12),
            OrderEvidenceCard(
              title: '到站凭证',
              evidence: order.deliveryEvidence!,
              heroTag: 'shopping-arrival-${order.orderNo}',
            ),
          ],
          if (order.statusName == '待自提' && order.pickup != null) ...[
            const SizedBox(height: 24),
            PickupCode(code: order.pickup!.code, orderNo: order.orderNo),
            const SizedBox(height: 8),
            Text(
              '请在 ${_dateTime(order.pickup!.expiresAt)} 前到站自提。',
              textAlign: TextAlign.center,
            ),
          ],
          if (order.pickup?.redeemedAt != null) ...[
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: const Text('自提已核销'),
              subtitle: Text(_dateTime(order.pickup!.redeemedAt!)),
            ),
          ],
          const SizedBox(height: 20),
          if (order.statusName == '待支付')
            FilledButton.icon(
              onPressed: () => _pay(context, store),
              icon: const Icon(Icons.payments_outlined),
              label: Text('确认演示支付 ¥${order.amount.toStringAsFixed(2)}'),
            ),
          if (order.statusName == '待支付' ||
              order.statusName == '待农户确认' ||
              order.statusName == '备货中')
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '库存与班次已占用，农户确认后开始备货。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (order.paymentStatus == '演示支付' && order.status != 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton.icon(
                onPressed: () => context.push('/after-sales/${order.orderNo}'),
                icon: const Icon(Icons.support_agent),
                label: Text(refund == null ? '申请退款/售后' : '查看退款/售后'),
              ),
            ),
          if (order.status == 0 && order.statusName != '退款审核中')
            OutlinedButton(
              onPressed: () => _cancelOrder(context, store, orderNo),
              child: const Text('取消订单'),
            ),
        ],
      ),
    );
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({required this.shipment});

  final ShipmentQuote shipment;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${shipment.route.origin} → ${shipment.route.destination}'),
            const SizedBox(height: 6),
            Text(
              '${_date(shipment.serviceDate)} · ${_time(shipment.cutoff)}截单 · '
              '预计${_time(shipment.arrival)}到站',
            ),
            Text(
                '${shipment.itemCount}件 · 运费¥${shipment.fee.toStringAsFixed(2)}'),
            if (shipment.route.dataMode == 'demo')
              Text('演示班次', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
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

String _date(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : '${date.month}月${date.day}日';
}

String _time(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

String _dateTime(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} '
    '${_time(value)}';
