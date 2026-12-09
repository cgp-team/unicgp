import 'package:flutter/material.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

class CheckoutAssistant extends StatelessWidget {
  const CheckoutAssistant({
    super.key,
    this.itemCount = 1,
    this.fresh = true,
    this.now,
    this.route,
  });

  final int itemCount;
  final bool fresh;
  final DateTime? now;
  final DeliveryRoute? route;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final time = now ?? DateTime.now();
    final cutoff = route?.cutoffTime ?? '11:00';
    final cutoffPassed = _afterCutoff(time, cutoff);
    final fee = route?.fee ?? 3;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Text('配送助手', style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            cutoffPassed
                ? '该线路今日$cutoff已停止接单，订单将顺延至明日班次。'
                : '该线路今日$cutoff停止接单，超时订单顺延至明日班次。',
          ),
          if (fresh) ...[
            const SizedBox(height: 6),
            const Text('叶菜等生鲜到货后建议24小时内取货。'),
          ],
          const SizedBox(height: 6),
          Text(
            itemCount > 1
                ? '已为你合并配载$itemCount款商品，运费${fee.toStringAsFixed(0)}元。'
                : '再加2件同线路商品，可合并配载，节省运费。',
          ),
        ],
      ),
    );
  }
}

bool _afterCutoff(DateTime time, String cutoff) {
  final parts = cutoff.split(':');
  final hour = int.tryParse(parts.first) ?? 11;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return time.hour * 60 + time.minute >= hour * 60 + minute;
}
