import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/platform/system_share.dart';
import 'package:unicgp/core/widgets/image_preview.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/parcel/presentation/parcel_screen.dart';

import 'screens_test.dart' show host;

void main() {
  testWidgets('image preview supports zoom and closes cleanly', (tester) async {
    await tester.pumpWidget(
      host(
        const Scaffold(
          body: ImagePreviewButton(
            image: AssetImage('assets/products/lotus-green.jpg'),
            heroTag: 'test-cargo-image',
            label: '货物照片',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ImagePreviewButton));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('货物照片'), findsWidgets);
    await tester.tap(find.byTooltip('关闭大图'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('parcel shares the actual order through the system channel', (
    tester,
  ) async {
    String? shared;
    const channel = MethodChannel('com.shanxiang.buspost/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        if (call.method == 'shareText') {
          shared = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return true;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    });
    await tester.pumpWidget(
      host(
        const CargoTrackingScreen(
          orderNo: 'HY20261203001',
          shareService: SystemShareService(available: true),
        ),
        overrides: [demoStoreProvider.overrideWith((ref) => DemoStore())],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('分享'));
    await tester.pumpAndSettle();

    expect(shared, contains('HY20261203001'));
    expect(shared, contains('高山脆李'));
    expect(shared, contains('云山村服务站 → 重庆中心城区站'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('share reports a system failure instead of claiming success', (
    tester,
  ) async {
    const channel = MethodChannel('com.shanxiang.buspost/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => false,
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    });
    await tester.pumpWidget(
      host(
        const Scaffold(
          body: ShareTextButton(
            text: '测试运单',
            label: '分享运单',
            service: SystemShareService(available: true),
          ),
        ),
      ),
    );
    await tester.tap(find.text('分享运单'));
    await tester.pumpAndSettle();

    expect(find.text('暂时无法打开系统分享，请稍后重试'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
