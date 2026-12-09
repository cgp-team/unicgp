import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/domain/product.dart';

class TraceabilityCard extends ConsumerWidget {
  const TraceabilityCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppStatusChip('产地溯源', icon: Icons.verified_outlined),
            const SizedBox(height: 16),
            _TraceRow(
              icon: Icons.person_outline,
              label: '生产主体',
              value: product.farmerName ?? '${product.fromVillage ?? '产地'}合作农户',
            ),
            _TraceRow(
              icon: Icons.location_on_outlined,
              label: '产地',
              value: product.fromVillage ?? '未标注',
            ),
            _TraceRow(
              icon: Icons.qr_code_2,
              label: '溯源批次',
              value: product.traceBatch ??
                  'CGP-${product.id.toString().padLeft(3, '0')}-01',
            ),
            _TraceRow(
              icon: Icons.content_cut_outlined,
              label: '采摘与备货',
              value: product.harvestInfo ??
                  (product.badge?.contains('现摘') == true
                      ? '接单后当日清晨采摘'
                      : '由产地农户确认备货时间'),
            ),
            _TraceRow(
              icon: Icons.local_shipping_outlined,
              label: '承运路径',
              value:
                  '${product.fromVillage ?? '产地'}服务站 → 客货邮班车 → ${store.pickupLocation}',
            ),
            const Divider(height: 24),
            Text(
              '检测记录',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            const Text('暂无检测报告上传，不作无农药承诺。'),
          ],
        ),
      ),
    );
  }
}

class _TraceRow extends StatelessWidget {
  const _TraceRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
