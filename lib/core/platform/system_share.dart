import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SystemShareService {
  const SystemShareService({this.available});

  final bool? available;

  static const _channel = MethodChannel('com.shanxiang.buspost/share');

  bool get supported =>
      available ??
      (!kIsWeb &&
          (Platform.isAndroid ||
              Platform.isIOS ||
              Platform.operatingSystem == 'ohos'));

  Future<bool> shareText(String text) async {
    if (!supported || text.trim().isEmpty) return false;
    try {
      return await _channel.invokeMethod<bool>('shareText', {'text': text}) ==
          true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

class ShareTextButton extends StatefulWidget {
  const ShareTextButton({
    super.key,
    required this.text,
    this.label,
    this.service = const SystemShareService(),
  });

  final String text;
  final String? label;
  final SystemShareService service;

  @override
  State<ShareTextButton> createState() => _ShareTextButtonState();
}

class _ShareTextButtonState extends State<ShareTextButton> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    if (!widget.service.supported) {
      await Clipboard.setData(ClipboardData(text: widget.text));
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('内容已复制，可粘贴分享')),
      );
      return;
    }
    final opened = await widget.service.shareText(widget.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('暂时无法打开系统分享，请稍后重试')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    if (label == null) {
      return IconButton(
        tooltip: '分享',
        onPressed: _busy ? null : _share,
        icon: const Icon(Icons.share_outlined),
      );
    }
    return OutlinedButton.icon(
      onPressed: _busy ? null : _share,
      icon: const Icon(Icons.share_outlined),
      label: Text(label),
    );
  }
}
