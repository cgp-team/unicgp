import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/presentation/delivery_proof_sheet.dart';
import 'package:unicgp/features/driver/presentation/driver_tools_screens.dart';
import 'package:unicgp/features/driver/presentation/driver_workspace_screen.dart';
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
}
