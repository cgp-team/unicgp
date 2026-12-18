import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PickupCode extends StatelessWidget {
  const PickupCode({super.key, required this.orderNo, this.code});

  final String orderNo;
  final String? code;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('取件核验码', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Semantics(
              label: '取件二维码，订单号 $orderNo',
              excludeSemantics: true,
              container: true,
              child: QrImageView(
                data: 'cgp-pickup:${code ?? orderNo}',
                size: 208,
                backgroundColor: Colors.white,
                padding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 12),
            Text(orderNo, style: Theme.of(context).textTheme.titleSmall),
            if (code != null) ...[
              const SizedBox(height: 4),
              Text(code!, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
