import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/send/presentation/send_screen.dart';

import 'screens_test.dart' show host;

class _PendingReadStorage extends MemoryDemoStorage {
  final readAllowed = Completer<void>();

  @override
  Future<String?> read(String key) async {
    await readAllowed.future;
    return super.read(key);
  }
}

class _FakePicker extends EvidencePicker {
  _FakePicker(this.paths);

  final List<String?> paths;

  @override
  bool get supported => true;

  @override
  Future<String?> pickImage() async => paths.removeAt(0);
}

void main() {
  testWidgets('a delayed draft restores unless the user has started editing', (
    tester,
  ) async {
    final storage = _PendingReadStorage();
    await storage.write(
      'send_draft',
      jsonEncode({'cargo': '上次寄件草稿', 'receiver': '陈雨'}),
    );
    final store = DemoStore(storage: storage);
    await tester.pumpWidget(host(
      const SendScreen(),
      overrides: [demoStoreProvider.overrideWith((ref) => store)],
    ));
    await tester.pump();
    expect(_fieldText(tester, 0), isEmpty);

    await tester.enterText(find.byType(TextFormField).first, '正在填写的新货物');
    storage.readAllowed.complete();
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 0), '正在填写的新货物');
    await tester.pump(const Duration(milliseconds: 500));
    expect(store.sendDraft?['cargo'], '正在填写的新货物');
    expect(store.sendDraft?['receiver'], isEmpty);
  });

  testWidgets('late draft, address book and cargo photos update the form', (
    tester,
  ) async {
    final storage = _PendingReadStorage();
    await storage.write(
      'send_draft',
      jsonEncode({
        'cargo': '手工红薯粉',
        'weight': '2',
        'count': '2',
        'volume': '0.08',
        'type': '生鲜农品',
        'fresh': true,
      }),
    );
    final store = DemoStore(storage: storage);
    final picker = _FakePicker([null, '/virtual/cargo.jpg']);
    await tester.pumpWidget(host(
      SendScreen(picker: picker),
      overrides: [demoStoreProvider.overrideWith((ref) => store)],
    ));
    storage.readAllowed.complete();
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 0), '手工红薯粉');
    expect(_fieldText(tester, 1), '2');
    expect(_fieldText(tester, 3), '0.08');

    await tester.tap(find.text('添加货物照片'));
    await tester.pumpAndSettle();
    expect(store.sendDraft?['photo'], isNull);
    await tester.tap(find.text('添加货物照片'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('更换货物照片'), findsOneWidget);
    expect(store.sendDraft?['photo'], '/virtual/cargo.jpg');

    await tester.scrollUntilVisible(
      find.text('从地址簿选择'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('从地址簿选择'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('李晓梅 13612345678'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(store.sendDraft?['receiver'], '李晓梅');
    expect(store.sendDraft?['mobile'], '13612345678');
    expect(store.sendDraft?['delivery'], '南山换乘站');

    await tester.tap(find.byTooltip('清除草稿'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('继续填写'));
    await tester.pumpAndSettle();
    expect(store.sendDraft?['cargo'], '手工红薯粉');
    expect(store.sendDraft?['photo'], '/virtual/cargo.jpg');
    await tester.tap(find.byTooltip('清除草稿'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除草稿').last);
    await tester.pumpAndSettle();
    expect(store.sendDraft, isNull);
    expect(storage.values.containsKey('send_draft'), isFalse);
    expect(tester.takeException(), isNull);
  });
}

String _fieldText(WidgetTester tester, int index) {
  return tester
      .widget<TextFormField>(find.byType(TextFormField).at(index))
      .controller!
      .text;
}
