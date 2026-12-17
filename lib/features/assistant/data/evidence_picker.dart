import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class EvidencePickerException implements Exception {
  const EvidencePickerException(this.code);

  final String code;
}

class EvidencePicker {
  const EvidencePicker();

  static const _channel = MethodChannel('com.shanxiang.buspost/evidence');

  bool get supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<String?> pickImage() async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('pickImage');
    } on PlatformException catch (error) {
      throw EvidencePickerException(error.code);
    }
  }
}
