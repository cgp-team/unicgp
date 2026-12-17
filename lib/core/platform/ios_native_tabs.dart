import 'dart:io';

import 'package:flutter/services.dart';

abstract final class IOSNativeTabs {
  static const _channel = MethodChannel('com.shanxiang.buspost/ios_components');

  static void setOnSelected(void Function(int index) onSelected) {
    if (!Platform.isIOS) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'selectTab') {
        onSelected((call.arguments['index'] as num).toInt());
      }
    });
  }

  static void clearOnSelected() {
    if (Platform.isIOS) _channel.setMethodCallHandler(null);
  }

  static Future<bool> supported() async {
    if (!Platform.isIOS) return false;
    try {
      return await _channel.invokeMethod<bool>('isLiquidGlassAvailable') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> sync({
    required bool visible,
    required int index,
    required bool dark,
  }) async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('setTabState', {
        'visible': visible,
        'index': index,
        'dark': dark,
      });
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
