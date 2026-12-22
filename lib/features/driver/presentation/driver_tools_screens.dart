import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';
import 'package:unicgp/features/driver/presentation/delivery_proof_sheet.dart';
import 'package:unicgp/features/driver/presentation/order_evidence_card.dart';

class DriverRoutesScreen extends ConsumerWidget {
  const DriverRoutesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shifts = ref.watch(demoStoreProvider).shifts;
    return Scaffold(
      appBar: AppBar(
          title: Text('今日排班 · ${DateTime.now().month}月${DateTime.now().day}日')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: shifts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final shift = shifts[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${shift.shiftCode} · ${shift.routeName}',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                      '${shift.plannedDepartureTime?.substring(0, 5)} 发车 · ${shift.statusName}'),
                  const Divider(),
                  for (final stop in shift.stops)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Text('${stop.sequenceNo}'),
                      title: Text(stop.stationName),
                      trailing: Text(_stopTime(shift, stop)),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

String _stopTime(DriverShift shift, DriverStop stop) {
  final parts = (shift.plannedDepartureTime ?? '').split(':');
  final hour = int.tryParse(parts.isNotEmpty ? parts.first : '') ?? 0;
  final minute = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
  final value = DateTime(2026, 1, 1, hour, minute)
      .add(Duration(minutes: stop.plannedMinutes ?? 0));
  return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}

class DriverEarningsScreen extends ConsumerWidget {
  const DriverEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final completedCargo =
        store.cargoOrders.where((order) => order.status == 4).toList();
    final completedShopping =
        store.productOrders.where((order) => order.status == 2).toList();
    final referenceAmount = completedCargo.fold<double>(
          0,
          (sum, order) => sum + order.fee,
        ) +
        completedShopping.fold<double>(
          0,
          (sum, order) => sum + order.shippingFee,
        );
    final completedShifts =
        store.shifts.where((shift) => (shift.status ?? 0) >= 2).length;
    return Scaffold(
      appBar: AppBar(title: const Text('收益参考')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '已完成订单运费参考',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '¥${referenceAmount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text('以上为本机订单运费汇总，不代表司机实际结算金额。'),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Card(
                  child: ListTile(
                    title: Text('$completedShifts'),
                    subtitle: const Text('完成班次'),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: ListTile(
                    title: Text(
                        '${completedCargo.length + completedShopping.length}'),
                    subtitle: const Text('完成交付'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('订单费用明细', style: Theme.of(context).textTheme.titleMedium),
          if (completedCargo.isEmpty && completedShopping.isEmpty)
            const Text('暂无已完成订单'),
          for (final order in completedCargo)
            Card(
              child: ListTile(
                title: Text(order.cargoName),
                subtitle: Text(order.orderNo),
                trailing: Text('+¥${order.fee.toStringAsFixed(2)}'),
              ),
            ),
          for (final order in completedShopping)
            Card(
              child: ListTile(
                title: Text(order.productName),
                subtitle: Text(order.orderNo),
                trailing: Text('+¥${order.shippingFee.toStringAsFixed(2)}'),
              ),
            ),
        ],
      ),
    );
  }
}

class DriverHandoverScreen extends ConsumerStatefulWidget {
  const DriverHandoverScreen({super.key});

  @override
  ConsumerState<DriverHandoverScreen> createState() => _DriverHandoverState();
}

class _DriverHandoverState extends ConsumerState<DriverHandoverScreen> {
  bool _opening = false;

  Future<void> _confirm(DriverHandover item) async {
    if (_opening) return;
    setState(() => _opening = true);
    final evidence = await showDeliveryProofSheet(
      context,
      title: '交接确认',
      action: '确认交接',
    );
    if (!mounted) return;
    setState(() => _opening = false);
    if (evidence == null) return;
    ref.read(demoStoreProvider).completeHandover(item.id, evidence: evidence);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('交接已确认')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('交接任务')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: store.handovers.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Text('班次交接记录；当前订单的装车与到站请在司机首页操作。'),
            );
          }
          final item = store.handovers[index - 1];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.cargoName,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(item.orderNo),
                      Text('${item.station} · ${item.nextVehicle}'),
                      const SizedBox(height: 16),
                      if (item.status == '已交接')
                        const Chip(label: Text('已交接'))
                      else
                        FilledButton.icon(
                          onPressed: _opening ? null : () => _confirm(item),
                          icon: const Icon(Icons.handshake_outlined),
                          label: const Text('确认交接'),
                        ),
                    ],
                  ),
                ),
              ),
              if (item.evidence != null) ...[
                const SizedBox(height: 8),
                OrderEvidenceCard(
                  title: '交接凭证',
                  evidence: item.evidence!,
                  heroTag: 'handover-evidence-${item.id}',
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
