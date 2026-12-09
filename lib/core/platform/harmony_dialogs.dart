import 'dart:io';

import 'package:flutter/services.dart';

abstract final class HarmonyDialogs {
  static const _channel =
      MethodChannel('com.shanxiang.buspost/harmony_dialogs');
  static const unsupported = Object();

  static Future<bool?> confirm({
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
  }) async {
    if (Platform.operatingSystem != 'ohos') return null;
    try {
      return await _channel.invokeMethod<bool>('showConfirmation', {
        'title': title,
        'message': message,
        'confirmLabel': confirmLabel,
        'cancelLabel': cancelLabel,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<Object?> showPanel({
    required String kind,
    required String label,
    required bool value,
    required List<Map<String, String>> options,
  }) async {
    if (Platform.operatingSystem != 'ohos') return null;
    try {
      return await _channel.invokeMethod<Object>('showPanel', {
        'kind': kind,
        'label': label,
        'value': value,
        'options': options,
      });
    } on PlatformException {
      return unsupported;
    } on MissingPluginException {
      return unsupported;
    }
  }

  static Future<bool?> vibrate(int milliseconds) async {
    if (Platform.operatingSystem != 'ohos') return null;
    try {
      return await _channel.invokeMethod<bool>('vibrate', {
        'duration': milliseconds,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
