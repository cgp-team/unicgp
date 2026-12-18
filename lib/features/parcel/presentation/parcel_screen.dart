import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/platform/system_share.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/widgets/image_preview.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/tracking_timeline.dart';
import 'package:unicgp/features/parcel/presentation/pickup_code.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/presentation/order_evidence_card.dart';

class ParcelScreen extends ConsumerStatefulWidget {
  const ParcelScreen({super.key});

  @override
  ConsumerState<ParcelScreen> createState() => _ParcelScreenState();
}

class _ParcelScreenState extends ConsumerState<ParcelScreen> {
  final _queryController = TextEditingController();
  String? _queryError;
  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _search() {
    final no = _queryController.text.trim();
    if (no.isEmpty) return;
    final store = ref.read(demoStoreProvider);
    final cargo = store.cargoOrders.where((item) => item.orderNo == no);
    final shopping = store.productOrders.where((item) => item.orderNo == no);
    if (cargo.isNotEmpty) {
      store.addRecentSearch(no);
      context.push('/parcel/$no');
    } else if (shopping.isNotEmpty) {
      store.addRecentSearch(no);
      context.push('/shopping-order/$no');
    } else {
      setState(() => _queryError = '未找到这个单号');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final store = ref.watch(demoStoreProvider);
    if (auth.status != AuthStatus.authenticated ||
        auth.session?.role != AppRole.customer) {
      return Scaffold(
        appBar: AppBar(title: const Text('订单与自提')),
        body: ContentContainer(
          maxWidth: 560,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    '登录后查看包裹',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () =>
                        context.push('/login?from=%2Fparcel', extra: true),
                    child: const Text('登录'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final showQueryTab =
        GoRouterState.of(context).uri.queryParameters['tab'] == 'query';
    return DefaultTabController(
      key: ValueKey(showQueryTab),
      length: 3,
      initialIndex: showQueryTab ? 2 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('订单与自提'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: const TabBar(
                  tabs: [
                    Tab(text: '我的购物'),
                    Tab(text: '我的寄货'),
                    Tab(text: '单号查询'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: ContentContainer(
          maxWidth: 920,
          fill: true,
          child: TabBarView(
            children: [
              _ShoppingList(orders: store.productOrders),
              _CargoList(orders: store.cargoOrders),
              ContentContainer(
                maxWidth: 640,
                fill: true,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    TextField(
                      controller: _queryController,
                      decoration: InputDecoration(
                        labelText: '运单号或购物订单号',
                        errorText: _queryError,
                        suffixIcon: IconButton(
                          tooltip: '查询',
                          onPressed: _queryController.text.trim().isEmpty
                              ? null
                              : _search,
                          icon: const Icon(Icons.search),
                        ),
                      ),
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() => _queryError = null),
                      onSubmitted: (_) => _search(),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed:
                          _queryController.text.trim().isEmpty ? null : _search,
                      icon: const Icon(Icons.search),
                      label: const Text('查询'),
                    ),
                    if (store.recentSearches.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text('最近查询',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final no in store.recentSearches)
                            ActionChip(
                              label: Text(no),
                              onPressed: () {
                                _queryController.text = no;
                                _search();
                              },
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CargoList extends StatelessWidget {
  const _CargoList({required this.orders});

  final List<CargoOrder> orders;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const Icon(Icons.inventory_2_outlined, size: 32),
            title: Text('${order.cargoName} · ${order.statusName}'),
            subtitle: Text(
                '${order.pickupStation} → ${order.deliveryStation}\n${order.eta}'),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/parcel/${order.orderNo}'),
          ),
        );
      },
    );
  }
}

class _ShoppingList extends StatelessWidget {
  const _ShoppingList({required this.orders});

  final List<ProductOrder> orders;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const Icon(Icons.shopping_bag_outlined, size: 32),
            title: Text(order.productName),
            subtitle: Text(
                '${order.statusName} · ¥${order.amount.toStringAsFixed(2)}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/shopping-order/${order.orderNo}'),
          ),
        );
      },
    );
  }
}

class CargoTrackingScreen extends ConsumerWidget {
  const CargoTrackingScreen({
    super.key,
    required this.orderNo,
    this.shareService = const SystemShareService(),
  });

  final String orderNo;
  final SystemShareService shareService;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref
        .watch(demoStoreProvider)
        .cargoOrders
        .where((item) => item.orderNo == orderNo);
    if (matches.isEmpty) {
      return Scaffold(
          appBar: AppBar(), body: const Center(child: Text('运单不存在')));
    }
    final order = matches.first;
    return Scaffold(
      appBar: AppBar(
        title: Text(order.statusName),
        actions: [
          ShareTextButton(
            service: shareService,
            text: '乡邮智联运单 ${order.orderNo}\n'
                '${order.cargoName} · ${order.statusName}\n'
                '${order.pickupStation} → ${order.deliveryStation}\n'
                '${order.eta}',
          ),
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
      body: ContentContainer(
        maxWidth: 840,
        fill: true,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(order.orderNo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.eta,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('${order.vehiclePlate} · ${order.driverName}'),
                ],
              ),
            ),
            if (order.photoPath != null) ...[
              const SizedBox(height: 16),
              ImagePreviewButton(
                image: FileImage(File(order.photoPath!)),
                heroTag: 'cargo-photo-${order.orderNo}',
                label: '货物照片',
              ),
            ],
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.cargoName,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Text('${order.pickupStation} → ${order.deliveryStation}'),
                    Text(
                        '${order.itemCount}件 · ${order.weightKg}kg · ¥${order.fee.toStringAsFixed(2)}'),
                    Text('收件人 ${order.receiver} ${order.receiverMobile}'),
                    Text(
                        '${order.cargoType}${order.volumeM3 == null ? '' : ' · ${order.volumeM3}m³'}'),
                    if (order.isFresh)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Chip(
                          avatar: Icon(Icons.eco_outlined),
                          label: Text('生鲜优先配载'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('联运路径', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final leg in order.legs)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.alt_route),
                  title: Text('${leg.from} → ${leg.to}'),
                  subtitle: Text(leg.vehicle),
                  trailing: Text(leg.status),
                ),
              ),
            if (order.loadingEvidence != null) ...[
              const SizedBox(height: 16),
              OrderEvidenceCard(
                title: '装车凭证',
                evidence: order.loadingEvidence!,
                heroTag: 'loading-evidence-${order.orderNo}',
              ),
            ],
            if (order.deliveryEvidence != null) ...[
              const SizedBox(height: 16),
              OrderEvidenceCard(
                title: '妥投凭证',
                evidence: order.deliveryEvidence!,
                heroTag: 'delivery-evidence-${order.orderNo}',
              ),
            ],
            const SizedBox(height: 24),
            Text('物流进度', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            TrackingTimeline(events: order.timeline),
            if (order.status != 4) ...[
              const SizedBox(height: 24),
              PickupCode(orderNo: order.orderNo),
            ],
          ],
        ),
      ),
    );
  }
}
