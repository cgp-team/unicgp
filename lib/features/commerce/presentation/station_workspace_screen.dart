import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

class StationWorkspaceScreen extends ConsumerWidget {
  const StationWorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('站点工作台'),
          actions: [
            IconButton(
              tooltip: '账号与演示数据',
              onPressed: () => context.push('/about'),
              icon: const Icon(Icons.account_circle_outlined),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: '班次规则'),
              Tab(text: '交接与到站'),
              Tab(text: '自提核销'),
              Tab(text: '退款审核'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _RouteRules(store: store),
            _StationHandovers(store: store),
            const _PickupVerification(),
            _StationRefunds(store: store),
          ],
        ),
      ),
    );
  }
}

class _RouteRules extends StatelessWidget {
  const _RouteRules({required this.store});

  final DemoStore store;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 860),
      children: [
        const AppHero(
          emphasized: false,
          title: '维护可达规则',
          subtitle: '截单、预计到站、容量与运价会用于导购和结算核验。',
        ),
        const SizedBox(height: 16),
        for (final route in store.deliveryRoutes) ...[
          Card(
            child: ListTile(
              leading: const Icon(Icons.route),
              title:
                  Text('${route.id} · ${route.origin} → ${route.destination}'),
              subtitle: Text(
                '${route.cutoffTime}截单 · ${route.arrivalTime}到站\n'
                '容量${route.reservedCapacity}/${route.capacity} · '
                '首件¥${route.fee.toStringAsFixed(2)} · 续件¥${route.extraItemFee.toStringAsFixed(2)}\n'
                '${route.cancelled ? '已停运' : '运行中'} · 演示班次',
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: '编辑${route.id}',
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: true,
                    builder: (_) => _RouteEditForm(route: route),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _RouteEditForm extends ConsumerStatefulWidget {
  const _RouteEditForm({required this.route});

  final DeliveryRoute route;

  @override
  ConsumerState<_RouteEditForm> createState() => _RouteEditFormState();
}

class _RouteEditFormState extends ConsumerState<_RouteEditForm> {
  final _formKey = GlobalKey<FormState>();
  late final _cutoff = TextEditingController(text: widget.route.cutoffTime);
  late final _arrival = TextEditingController(text: widget.route.arrivalTime);
  late final _fee = TextEditingController(text: '${widget.route.fee}');
  late final _extraFee =
      TextEditingController(text: '${widget.route.extraItemFee}');
  late final _capacity =
      TextEditingController(text: '${widget.route.capacity}');
  late final Set<int> _weekdays = {...widget.route.operatingWeekdays};
  late bool _cancelled = widget.route.cancelled;

  @override
  void dispose() {
    for (final controller in [_cutoff, _arrival, _fee, _extraFee, _capacity]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    try {
      ref.read(demoStoreProvider).updateDeliveryRoute(
            id: widget.route.id,
            cutoffTime: _cutoff.text,
            arrivalTime: _arrival.text,
            fee: double.parse(_fee.text),
            extraItemFee: double.parse(_extraFee.text),
            capacity: int.parse(_capacity.text),
            operatingWeekdays: _weekdays.toList()..sort(),
            cancelled: _cancelled,
          );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('班次规则已保存')),
      );
      Navigator.of(context).pop();
    } on StateError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${widget.route.id} · 班次规则',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: _TimeField(controller: _cutoff, label: '截单时间')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _TimeField(controller: _arrival, label: '预计到站')),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                      child: _NumberField(
                          controller: _fee, label: '首件运费', decimal: true)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _NumberField(
                          controller: _extraFee, label: '续件运费', decimal: true)),
                  const SizedBox(width: 12),
                  Expanded(
                      child:
                          _NumberField(controller: _capacity, label: '班次容量')),
                ],
              ),
              const SizedBox(height: 16),
              Text('运行日', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (var day = 1; day <= 7; day++)
                    ChoiceChip(
                      label: Text('周${'一二三四五六日'[day - 1]}'),
                      selected: _weekdays.contains(day),
                      onSelected: (_) => setState(() {
                        if (!_weekdays.add(day)) _weekdays.remove(day);
                      }),
                    ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('停运此班次'),
                subtitle: const Text('停运后不能再锁定新订单，相关订单需要退款处理'),
                value: _cancelled,
                onChanged: (value) => setState(() => _cancelled = value),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('保存班次规则'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label, hintText: 'HH:mm'),
      validator: (value) =>
          RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$').hasMatch(value ?? '')
              ? null
              : '请输入有效时间',
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField(
      {required this.controller, required this.label, this.decimal = false});

  final TextEditingController controller;
  final String label;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        if (decimal)
          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))
        else
          FilteringTextInputFormatter.digitsOnly,
      ],
      validator: (value) {
        final number = num.tryParse(value ?? '');
        return number == null || number < 0 ? '请输入有效数值' : null;
      },
    );
  }
}

class _StationHandovers extends StatelessWidget {
  const _StationHandovers({required this.store});

  final DemoStore store;

  @override
  Widget build(BuildContext context) {
    final orders = store.productOrders
        .where(
          (order) => order.statusName == '待交接' || order.statusName == '运输中',
        )
        .toList();
    if (orders.isEmpty) {
      return const Center(
        child: MessageView(
          icon: Icons.handshake_outlined,
          title: '暂无待处理交接',
          message: '农户完成备货后，订单会出现在这里。',
        ),
      );
    }
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
      children: [
        for (final order in orders) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.orderNo,
                      style: Theme.of(context).textTheme.titleSmall),
                  Text('${order.productName} · ${order.quantity}件'),
                  Text(
                      '${order.statusName} · ${order.pickupStation ?? order.address}'),
                  const SizedBox(height: 12),
                  if (order.statusName == '待交接')
                    FilledButton.icon(
                      onPressed: () => store.stationHandover(order.orderNo),
                      icon: const Icon(Icons.handshake_outlined),
                      label: const Text('确认交接'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: () => store.stationArrive(order.orderNo),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('确认到站并通知买家'),
                    ),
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

class _PickupVerification extends ConsumerStatefulWidget {
  const _PickupVerification();

  @override
  ConsumerState<_PickupVerification> createState() =>
      _PickupVerificationState();
}

class _PickupVerificationState extends ConsumerState<_PickupVerification> {
  final _formKey = GlobalKey<FormState>();
  final _orderController = TextEditingController();
  final _codeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _orderController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _verify() {
    if (!_formKey.currentState!.validate()) return;
    final store = ref.read(demoStoreProvider);
    final verified = store.verifyPickup(
      _codeController.text,
      orderNo: _orderController.text.trim(),
    );
    setState(() => _error = verified ? null : '订单号或核验码无效、已过期或已使用');
    if (verified) {
      _orderController.clear();
      _codeController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('自提核销已完成')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref
        .watch(demoStoreProvider)
        .productOrders
        .where((order) => order.statusName == '待自提')
        .toList();
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 720),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('自提核销', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _orderController,
                decoration: const InputDecoration(labelText: '订单号'),
                validator: (value) =>
                    value?.trim().isEmpty == true ? '请输入订单号' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _codeController,
                decoration:
                    InputDecoration(labelText: '自提核验码', errorText: _error),
                validator: (value) =>
                    value?.trim().isEmpty == true ? '请输入核验码' : null,
                onFieldSubmitted: (_) => _verify(),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _verify,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('核销自提'),
              ),
              const SizedBox(height: 8),
              const Text('第一阶段使用核验码输入；相机扫码能力待按平台验证。'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('待自提订单', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final order in pending)
          Card(
            child: ListTile(
              title: Text(order.orderNo),
              subtitle: Text('${order.productName} · ${order.quantity}件'),
              trailing: IconButton(
                tooltip: '填写订单号',
                onPressed: () =>
                    setState(() => _orderController.text = order.orderNo),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
      ],
    );
  }
}

class _StationRefunds extends StatelessWidget {
  const _StationRefunds({required this.store});

  final DemoStore store;

  @override
  Widget build(BuildContext context) {
    if (store.refundRequests.isEmpty) {
      return const Center(child: Text('暂无退款申请'));
    }
    return ListView(
      padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
      children: [
        for (final refund in store.refundRequests) ...[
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
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => store.reviewRefund(
                              refund.id,
                              approve: true,
                              note: '站点审核通过（演示）',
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
                              note: '站点拒绝退款，请补充凭证',
                            ),
                            child: const Text('拒绝'),
                          ),
                        ),
                      ],
                    ),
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
