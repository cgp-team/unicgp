import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/presentation/delivery_proof_sheet.dart';
import 'package:unicgp/features/driver/presentation/driver_tools_screens.dart';
import 'package:unicgp/features/driver/presentation/driver_workspace_screen.dart';
import 'package:unicgp/features/mall/presentation/shopping_orders_screen.dart';
import 'package:unicgp/features/parcel/presentation/parcel_screen.dart';
import 'package:unicgp/features/parcel/presentation/pickup_code.dart';

import 'screens_test.dart' show host;

class _ProofPicker extends EvidencePicker {
  const _ProofPicker();

  @override
  bool get supported => true;

  @override
  Future<String?> pickImage() async => '/virtual/driver-proof.jpg';
}

void main() {
  testWidgets('proof sheet preserves the selected image and note', (
    tester,
  ) async {
    OrderEvidence? result;
    await tester.pumpWidget(
      host(
        Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () async {
                result = await showDeliveryProofSheet(
                  context,
                  title: '装车确认',
                  action: '确认装车',
                  picker: const _ProofPicker(),
                );
              },
              child: const Text('打开装车确认'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开装车确认'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加现场照片'));
    await tester.pumpAndSettle();
    expect(find.text('更换现场照片'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '包装完好');
    await tester.tap(find.text('确认装车'));
    await tester.pumpAndSettle();

    expect(result?.imagePath, '/virtual/driver-proof.jpg');
    expect(result?.note, '包装完好');
    expect(tester.takeException(), isNull);
  });

  testWidgets('cargo cancellation is inert and submitted evidence is visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = DemoStore();
    final orderNo = store.cargoOrders[1].orderNo;
    await tester.pumpWidget(
      host(
        const DriverWorkspaceScreen(),
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认装车'));
    await tester.pumpAndSettle();
    expect(find.text('装车确认'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(store.cargoOrders[1].status, 1);

    await tester.tap(find.text('确认装车'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '两件货物已核对');
    await tester.tap(find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('确认装车'),
    ));
    await tester.pumpAndSettle();

    expect(store.cargoOrders[1].status, 2);
    expect(store.cargoOrders[1].loadingEvidence?.note, '两件货物已核对');
    expect(store.notifications.first.orderNo, orderNo);
    store.advanceCargo(
      orderNo,
      evidence: const OrderEvidence(
        imagePath: '/virtual/delivery-proof.jpg',
        note: '收件人已核验',
        time: '刚刚',
      ),
    );
    await tester.pumpWidget(
      host(
        CargoTrackingScreen(orderNo: orderNo),
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('妥投凭证'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(PickupCode), findsNothing);
    expect(find.text('收件人已核验'), findsOneWidget);
    expect(store.cargoOrders[1].status, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('handover cancellation and confirmation keep accurate state', (
    tester,
  ) async {
    final store = DemoStore();
    await tester.pumpWidget(
      host(
        const DriverHandoverScreen(),
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
      ),
    );
    await tester.tap(find.text('确认交接').first);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(store.handovers.first.status, '待交接');

    await tester.tap(find.text('确认交接').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '包装与数量均已交接');
    await tester.tap(find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('确认交接'),
    ));
    await tester.pumpAndSettle();

    expect(store.handovers.first.status, '已交接');
    expect(store.handovers.first.evidence?.note, '包装与数量均已交接');
    expect(find.text('交接凭证'), findsOneWidget);
    store.completeHandover(store.handovers.first.id);
    expect(store.handovers.first.evidence?.note, '包装与数量均已交接');
    expect(tester.takeException(), isNull);
  });

  testWidgets('shopping driver evidence and handovers survive restore', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = MemoryDemoStorage();
    final store = DemoStore(
      storage: storage,
      clock: () => DateTime(2026, 12, 18, 9),
    );
    store.addToCart(
      store.products.singleWhere((item) => item.id == 13),
      variantId: 'v13-500',
      quantity: 2,
    );
    final order = store.checkoutCart(pickupStation: '南坪自提点');
    store.payProductOrder(order.orderNo);
    final suborder = order.farmerSuborders.single;
    store.farmerOrderAction(
      farmerId: 3,
      orderNo: order.orderNo,
      suborderId: suborder.id,
      action: 'accept',
    );
    store.farmerOrderAction(
      farmerId: 3,
      orderNo: order.orderNo,
      suborderId: suborder.id,
      action: 'ready',
    );
    final handover = store.handovers.singleWhere(
      (item) => item.orderNo == order.orderNo,
    );

    await tester.pumpWidget(
      host(
        const DriverWorkspaceScreen(),
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey('shopping-driver-${order.orderNo}'));
    expect(find.text(order.orderNo), findsOneWidget);

    final loadingButton = find.descendant(
      of: card,
      matching: find.text('确认装车'),
    );
    await tester.ensureVisible(loadingButton);
    await tester.tap(loadingButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '购物商品已核对装车');
    await tester.tap(find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('确认装车'),
    ));
    await tester.pumpAndSettle();

    expect(order.statusName, '运输中');
    expect(order.loadingEvidence?.note, '购物商品已核对装车');
    expect(handover.status, '已交接');
    expect(handover.evidence?.note, '购物商品已核对装车');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    final arrivalButton = find.descendant(
      of: card,
      matching: find.text('确认到站'),
    );
    await tester.ensureVisible(arrivalButton);
    await tester.tap(arrivalButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '到站数量已核对');
    await tester.tap(find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('确认到站'),
    ));
    await tester.pumpAndSettle();

    expect(order.statusName, '待自提');
    expect(order.deliveryEvidence?.note, '到站数量已核对');
    await store.persisted;

    final restored = DemoStore(
      storage: storage,
      clock: () => DateTime(2026, 12, 18, 9),
    );
    await restored.restored;
    final restoredOrder = restored.productOrders.singleWhere(
      (item) => item.orderNo == order.orderNo,
    );
    final restoredHandover = restored.handovers.singleWhere(
      (item) => item.orderNo == order.orderNo,
    );
    expect(restoredOrder.loadingEvidence?.note, '购物商品已核对装车');
    expect(restoredOrder.deliveryEvidence?.note, '到站数量已核对');
    expect(restoredHandover.status, '已交接');
    expect(restoredHandover.evidence?.note, '购物商品已核对装车');

    await tester.pumpWidget(
      host(
        ShoppingOrderDetailScreen(orderNo: order.orderNo),
        overrides: [demoStoreProvider.overrideWith((ref) => restored)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('装车凭证'), 200);
    expect(find.text('购物商品已核对装车'), findsWidgets);
    await tester.scrollUntilVisible(find.text('到站凭证'), 200);
    expect(find.text('到站数量已核对'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('earnings reference uses completed order fees from the store', (
    tester,
  ) async {
    final store = DemoStore();
    store.advanceShift(1);
    store.advanceShift(1);
    final expected = store.cargoOrders
            .where((item) => item.status == 4)
            .fold<double>(0, (sum, item) => sum + item.fee) +
        store.productOrders
            .where((item) => item.status == 2)
            .fold<double>(0, (sum, item) => sum + item.shippingFee);

    await tester.pumpWidget(
      host(
        const DriverEarningsScreen(),
        overrides: [demoStoreProvider.overrideWith((ref) => store)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('¥${expected.toStringAsFixed(2)}'), findsOneWidget);
    expect(find.textContaining('不代表司机实际结算金额'), findsOneWidget);
  });
}
