import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:unicgp/core/platform/harmony_card_data.dart';

typedef HarmonyRouteHandler = void Function(String path);

class HarmonyLiveViewResult {
  const HarmonyLiveViewResult({required this.enabled, this.message});

  final bool enabled;
  final String? message;
}

abstract final class HarmonyIntents {
  static const _channel =
      MethodChannel('com.shanxiang.buspost/harmony_intents');
  static HarmonyRouteHandler? _onRoute;

  static void initialize(HarmonyRouteHandler onRoute) {
    if (Platform.operatingSystem != 'ohos') return;
    _onRoute = onRoute;
    _channel.setMethodCallHandler(_handleCall);
    unawaited(_markReady());
  }

  static Future<void> _markReady() async {
    try {
      await _channel.invokeMethod<void>('ready');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  static void dispose() {
    if (Platform.operatingSystem != 'ohos') return;
    _onRoute = null;
    _channel.setMethodCallHandler(null);
  }

  static Future<void> _handleCall(MethodCall call) async {
    if (call.method != 'openRoute') return;
    final arguments = call.arguments as Map<Object?, Object?>;
    final rawUri = arguments['uri']?.toString() ?? '';
    var path = rawUri.isEmpty ? null : harmonyDeepLinkRoute(Uri.parse(rawUri));
    path ??= harmonyTargetRoute(
      arguments['target']?.toString() ?? '',
      arguments['orderNo']?.toString() ?? '',
    );
    if (path != null) _onRoute?.call(path);
  }

  static Future<HarmonyLiveViewResult> syncLiveView(
    bool enabled,
    Map<String, Object> data,
  ) async {
    if (Platform.operatingSystem != 'ohos') {
      return HarmonyLiveViewResult(
        enabled: enabled,
        message: enabled ? '已开启运单状态更新' : null,
      );
    }
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'syncLiveView',
        {'enabled': enabled, ...data},
      );
      return HarmonyLiveViewResult(
        enabled: result?['enabled'] == true,
        message: result?['message']?.toString(),
      );
    } on PlatformException {
      return const HarmonyLiveViewResult(
        enabled: false,
        message: '暂时无法开启运单实况，请稍后重试',
      );
    } on MissingPluginException {
      return const HarmonyLiveViewResult(
        enabled: false,
        message: '当前系统不支持运单实况',
      );
    }
  }

  static Future<bool> syncParcelCard(Map<String, Object> data) async {
    if (Platform.operatingSystem != 'ohos') return false;
    try {
      return await _channel.invokeMethod<bool>('syncParcelCard', data) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
