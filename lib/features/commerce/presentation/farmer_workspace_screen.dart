import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class FarmerWorkspaceScreen extends ConsumerWidget {
  const FarmerWorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farmerId = ref.watch(authControllerProvider).session?.userId ?? 3;
    final farmName = farmerId == 3 ? '李师傅家庭农场' : '陈姐生态农场';
    return DefaultTabController(
      key: ValueKey('farmer-tabs-$farmerId'),
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(farmName),
          actions: [
            Tooltip(
              message: '用户页',
              child: TextButton.icon(
                onPressed: () => context.push('/user'),
                icon: const Icon(Icons.person_outline, size: 18),
                label: const Text('用户页'),
              ),
            ),
            IconButton(
              tooltip: '上架商品',
              onPressed: () => context.push('/farmer/product'),
              icon: const Icon(Icons.add),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: '商品与批次'),
              Tab(text: '订单备货'),
              Tab(text: '退款审核'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _FarmerProducts(farmerId: farmerId),
            _FarmerOrders(farmerId: farmerId),
            _FarmerRefunds(farmerId: farmerId),
          ],
        ),
      ),
    );
  }
}

class _FarmerProducts extends ConsumerWidget {
  const _FarmerProducts({required this.farmerId});

  final int farmerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref
        .watch(demoStoreProvider)
        .products
        .where((item) => item.farmerId == farmerId)
        .toList();
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 860),
      children: [
        const AppHero(
          emphasized: false,
          title: '维护可售信息（演示）',
          subtitle: '规格、价格、采摘批次和库存会同步到商城与导购。',
        ),
        const SizedBox(height: 16),
        for (final product in products) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ProductImage(
                          image: product.image, width: 64, height: 64),
                    ),
                    title: Text(product.name),
                    subtitle: Text(
                        '${product.fromVillage ?? '产地待确认'} · 总库存${product.stock ?? 0}'),
                    trailing: IconButton(
                      tooltip: '编辑${product.name}',
                      onPressed: () =>
                          context.push('/farmer/product/${product.id}'),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  for (final variant in product.availableVariants)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      onTap: () => context.push(
                        '/farmer/product/${product.id}?variant=${variant.id}',
                      ),
                      title: Text(variant.label),
                      subtitle: Text('批次 ${batchDisplayName(variant.batchId)}'),
                      trailing: Text(
                          '${variant.stock}${variant.unit} · ¥${variant.price.toStringAsFixed(2)}'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (products.isEmpty)
          const MessageView(
            icon: Icons.inventory_2_outlined,
            title: '还没有上架商品',
            message: '点击右上角加号创建商品与批次。',
          ),
      ],
    );
  }
}

class _FarmerOrders extends ConsumerStatefulWidget {
  const _FarmerOrders({required this.farmerId});

  final int farmerId;

  @override
  ConsumerState<_FarmerOrders> createState() => _FarmerOrdersState();
}

class _FarmerOrdersState extends ConsumerState<_FarmerOrders> {
  bool _activeOnly = true;

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    final entries = <({ProductOrder order, FarmerSubOrder suborder})>[
      for (final order in store.productOrders)
        for (final suborder in order.farmerSuborders)
          if (suborder.farmerId == widget.farmerId)
            (order: order, suborder: suborder),
    ];
    final active = entries
        .where(
          (item) =>
              item.order.status != 3 &&
              item.order.statusName != '已完成' &&
              item.order.statusName != '退款审核中',
        )
        .toList();
    final visible = _activeOnly ? active : entries;
    if (entries.isEmpty) {
      return const Center(
        child: MessageView(
          icon: Icons.inventory_2_outlined,
          title: '暂无备货订单',
          message: '买家完成演示支付后，子订单会出现在这里。',
        ),
      );
    }
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text('进行中（${active.length}）')),
            ButtonSegment(value: false, label: Text('全部（${entries.length}）')),
          ],
          selected: {_activeOnly},
          onSelectionChanged: (value) =>
              setState(() => _activeOnly = value.first),
        ),
        const SizedBox(height: 12),
        if (visible.isEmpty)
          const MessageView(
            icon: Icons.task_alt,
            title: '当前没有进行中的备货',
            message: '可切换到“全部”查看历史订单。',
          ),
        for (final entry in visible) ...[
          _FarmerOrderCard(
            order: entry.order,
            suborder: entry.suborder,
            farmerId: widget.farmerId,
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _FarmerOrderCard extends ConsumerWidget {
  const _FarmerOrderCard({
    required this.order,
    required this.suborder,
    required this.farmerId,
  });

  final ProductOrder order;
  final FarmerSubOrder suborder;
  final int farmerId;

  void _action(BuildContext context, WidgetRef ref, String action) {
    final updated = ref.read(demoStoreProvider).farmerOrderAction(
          farmerId: farmerId,
          orderNo: order.orderNo,
          suborderId: suborder.id,
          action: action,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(updated ? '订单状态已更新' : '当前状态不能执行此操作')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(order.orderNo, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final item in suborder.items)
              Text(
                  '${item.productName} · ${item.specification} ×${item.quantity}'),
            const SizedBox(height: 8),
            Text('${suborder.status} · ${order.paymentStatus}'),
            Text('自提点：${order.pickupStation ?? order.address}'),
            if (order.paymentStatus != '演示支付') const Text('等待买家完成演示支付'),
            if (suborder.status == FarmerSubOrder.pending &&
                order.paymentStatus == '演示支付') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _action(context, ref, 'accept'),
                      child: const Text('确认接单'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _action(context, ref, 'reject'),
                      child: const Text('缺货拒绝'),
                    ),
                  ),
                ],
              ),
            ],
            if (suborder.status == FarmerSubOrder.preparing &&
                order.paymentStatus == '演示支付') ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _action(context, ref, 'ready'),
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('备货完成'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FarmerRefunds extends ConsumerWidget {
  const _FarmerRefunds({required this.farmerId});

  final int farmerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final requests = store.refundRequests.where((refund) {
      final order = store.productOrders
          .where((item) => item.orderNo == refund.orderNo)
          .firstOrNull;
      return order?.items.any((item) => item.farmerId == farmerId) == true;
    }).toList();
    if (requests.isEmpty) {
      return const Center(
        child: MessageView(
          icon: Icons.support_agent_outlined,
          title: '暂无退款申请',
          message: '买家提交售后申请后会显示在这里。',
        ),
      );
    }
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
      children: [
        for (final refund in requests) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${refund.orderNo} · ${refund.reason}'),
                  Text(
                      '${refund.description}\n¥${refund.amount.toStringAsFixed(2)} · ${refund.status}'),
                  if (refund.status == '待审核') ...[
                    const SizedBox(height: 12),
                    if (store.productOrders
                        .firstWhere((order) => order.orderNo == refund.orderNo)
                        .items
                        .every((item) => item.farmerId == farmerId))
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => store.reviewRefund(
                                refund.id,
                                approve: true,
                                farmerId: farmerId,
                                note: '农户审核通过（演示）',
                              ),
                              child: const Text('同意退款（演示）'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => store.reviewRefund(
                                refund.id,
                                approve: false,
                                farmerId: farmerId,
                                note: '农户拒绝退款，请补充凭证',
                              ),
                              child: const Text('拒绝'),
                            ),
                          ),
                        ],
                      )
                    else
                      const Text('多农户订单由站点统一审核'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
