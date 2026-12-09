import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SpeechInputException implements Exception {
  const SpeechInputException(this.code);

  final String code;
}

class SpeechInput {
  const SpeechInput();

  static const _channel = MethodChannel('com.shanxiang.buspost/speech');

  bool get supported => !kIsWeb && Platform.isAndroid;

  Future<bool> isAvailable() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('isAvailable') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<String?> listen() async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('listen');
    } on PlatformException catch (error) {
      throw SpeechInputException(error.code);
    }
  }

  Future<void> cancel() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
