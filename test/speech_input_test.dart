import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/assistant/data/speech_input.dart';
import 'package:unicgp/features/assistant/presentation/smart_guide_sheet.dart';

class _FakeSpeechInput extends SpeechInput {
  _FakeSpeechInput();

  int listenCalls = 0;

  @override
  bool get supported => true;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<String?> listen() async {
    listenCalls++;
    return '周末家庭聚餐';
  }

  @override
  Future<void> cancel() async {}
}

class _CancelSpeechInput extends SpeechInput {
  final completer = Completer<String?>();

  @override
  bool get supported => true;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<String?> listen() => completer.future;

  @override
  Future<void> cancel() async {
    if (!completer.isCompleted) {
      completer.completeError(const SpeechInputException('recognition_7'));
    }
  }
}

void main() {
  testWidgets('speech recognition returns text for user confirmation', (
    tester,
  ) async {
    final speech = _FakeSpeechInput();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: SmartGuideSheet(speechInput: speech)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('发送'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('语音输入'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, '周末家庭聚餐');
    expect(speech.listenCalls, 1);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('发送'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNotNull,
    );
    expect(
      find.widgetWithText(TextField, '周末家庭聚餐'),
      findsOneWidget,
    );
  });

  testWidgets('stopping speech ignores a late recognition error', (
    tester,
  ) async {
    final speech = _CancelSpeechInput();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: SmartGuideSheet(speechInput: speech)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('语音输入'));
    await tester.pump();
    expect(find.byTooltip('停止语音输入'), findsOneWidget);

    await tester.tap(find.byTooltip('停止语音输入'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('语音输入'), findsOneWidget);
    expect(find.text('暂未听清，请再试一次或改用文字输入'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
