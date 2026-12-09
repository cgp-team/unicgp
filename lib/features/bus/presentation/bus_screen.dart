import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class BusScreen extends ConsumerStatefulWidget {
  const BusScreen({super.key});

  @override
  ConsumerState<BusScreen> createState() => _BusScreenState();
}

class _BusScreenState extends ConsumerState<BusScreen> {
  int _selectedLine = 0;

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(demoStoreProvider).busLines;
    final line = lines[_selectedLine];
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('实时公交')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context),
        children: [
          Row(
            children: [
              Icon(Icons.my_location, color: colors.primary),
              const SizedBox(width: 8),
              const Text('云山村'),
              const SizedBox(width: 8),
              Text(
                '附近 ${lines.length} 条线路',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < lines.length; index++)
                ChoiceChip(
                  label: Text(lines[index].name),
                  selected: _selectedLine == index,
                  onSelected: (_) => setState(() => _selectedLine = index),
                ),
            ],
          ),
          const SizedBox(height: 20),
          AppHero(
            emphasized: false,
            leading: const AppStatusChip(
              '实时班次',
              icon: Icons.directions_bus_outlined,
            ),
            title: line.name,
            subtitle: '${line.from} → ${line.to}',
          ),
          const SizedBox(height: 24),
          Text('途经站点', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (var index = 0; index < line.stops.length; index++)
            Row(
              children: [
                Column(
                  children: [
                    Icon(
                      index == 0 ? Icons.trip_origin : Icons.circle,
                      size: index == 0 ? 18 : 10,
                      color: colors.primary,
                    ),
                    if (index != line.stops.length - 1)
                      Container(
                        width: 2,
                        height: 30,
                        color: colors.outlineVariant,
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(line.stops[index])),
              ],
            ),
          const SizedBox(height: 24),
          Text('运行车辆', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final vehicle in line.vehicles) ...[
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.directions_bus),
                ),
                title: Text(vehicle.plate),
                subtitle: Text('下一站 ${vehicle.nextStop}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${vehicle.etaMinutes} 分钟',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      vehicle.loadStatus,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
