import 'dart:io';

import 'package:flutter/services.dart';

abstract final class HarmonyTabs {
  static const _channel =
      MethodChannel('com.shanxiang.buspost/harmony_dialogs');

  static void setOnSelected(void Function(int index) onSelected) {
    if (Platform.operatingSystem != 'ohos') return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'selectTab') {
        onSelected((call.arguments['index'] as num).toInt());
      }
    });
  }

  static void clearOnSelected() {
    if (Platform.operatingSystem == 'ohos') {
      _channel.setMethodCallHandler(null);
    }
  }

  static Future<void> sync({
    required bool visible,
    required int index,
    required bool dark,
  }) async {
    if (Platform.operatingSystem != 'ohos') return;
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
