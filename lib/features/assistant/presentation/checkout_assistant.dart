import 'package:flutter/material.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';

class CheckoutAssistant extends StatelessWidget {
  const CheckoutAssistant({super.key, required this.quote});

  final CommerceQuote quote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
              Icon(Icons.route, size: 20, color: colors.primary),
              const SizedBox(width: 8),
              Text('配送信息', style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              const Text('规则核验'),
            ],
          ),
          const SizedBox(height: 12),
          for (final shipment in quote.shipments) ...[
            Text('${shipment.route.origin} → ${shipment.route.destination}'),
            const SizedBox(height: 4),
            Text(
              '${_date(shipment.serviceDate)} · ${_time(shipment.cutoff)}截单 · '
              '预计${_time(shipment.arrival)}到站',
            ),
            Text(
                '${shipment.itemCount}件 · 运费¥${shipment.fee.toStringAsFixed(2)}'),
            if (shipment.route.dataMode == 'demo')
              Text('演示班次', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 10),
          ],
          Text('取货期限：到站后${quote.pickupHours}小时内，具体以商品批次为准。'),
          for (final warning in quote.warnings) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.schedule, size: 18, color: colors.error),
                const SizedBox(width: 6),
                Expanded(child: Text(warning)),
              ],
            ),
          ],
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
