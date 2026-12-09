import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:unicgp/features/parcel/presentation/pickup_code.dart';

void main() {
  testWidgets('pickup code renders a real QR with the order number', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PickupCode(orderNo: 'HY20261203001')),
      ),
    );

    expect(find.byType(QrImageView), findsOneWidget);
    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(QrImageView),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(paint.painter, isA<QrPainter>());
    expect(
      find.bySemanticsLabel(RegExp('取件二维码，订单号 HY20261203001')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
