import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/presentation/delivery_proof_sheet.dart';
import 'package:unicgp/features/driver/presentation/order_evidence_card.dart';

class DriverRoutesScreen extends ConsumerWidget {
  const DriverRoutesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shifts = ref.watch(demoStoreProvider).shifts;
    return Scaffold(
      appBar: AppBar(title: const Text('今日排班')),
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
                      trailing: Text('+${stop.plannedMinutes ?? 0}分钟'),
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

class DriverEarningsScreen extends StatelessWidget {
  const DriverEarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('运输收益')),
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
                Text('本月预估收益',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary)),
                const SizedBox(height: 8),
                Text('¥1,286.50',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Expanded(
                  child: Card(
                      child:
                          ListTile(title: Text('18'), subtitle: Text('完成班次')))),
              Expanded(
                  child: Card(
                      child:
                          ListTile(title: Text('42'), subtitle: Text('交付货物')))),
            ],
          ),
          const SizedBox(height: 20),
          Text('收益明细', style: Theme.of(context).textTheme.titleMedium),
          const Card(
              child: ListTile(
                  title: Text('347路 · 12月2日'), trailing: Text('+¥86.00'))),
          const Card(
              child: ListTile(
                  title: Text('320路 · 12月1日'), trailing: Text('+¥64.00'))),
          const Card(
              child: ListTile(
                  title: Text('347路 · 11月30日'), trailing: Text('+¥52.00'))),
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
      appBar: AppBar(title: const Text('货物交接')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: store.handovers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = store.handovers[index];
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
