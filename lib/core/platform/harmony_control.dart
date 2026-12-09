import 'dart:io';

import 'package:flutter/material.dart';
import 'package:unicgp/core/platform/harmony_dialogs.dart';

class HarmonyControl extends StatelessWidget {
  const HarmonyControl({
    super.key,
    required this.kind,
    required this.label,
    this.value = false,
    this.options = const [],
    this.onChanged,
    this.onRoute,
  });

  final String kind;
  final String label;
  final bool value;
  final List<Map<String, String>> options;
  final ValueChanged<bool>? onChanged;
  final ValueChanged<String>? onRoute;

  Future<void> _open(BuildContext context) async {
    final result = await HarmonyDialogs.showPanel(
      kind: kind,
      label: label,
      value: value,
      options: options,
    );
    if (result is bool) {
      onChanged?.call(result);
    } else if (result is String) {
      onRoute?.call(result);
    } else if (identical(result, HarmonyDialogs.unsupported) &&
        context.mounted) {
      if (kind == 'toggle') {
        onChanged?.call(!value);
      } else {
        final route = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final option in options)
                  ListTile(
                    title: Text(option['label']!),
                    onTap: () =>
                        Navigator.of(sheetContext).pop(option['route']),
                  ),
              ],
            ),
          ),
        );
        if (route != null) onRoute?.call(route);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.operatingSystem != 'ohos') {
      if (kind == 'toggle') {
        return Switch(value: value, onChanged: onChanged);
      }
      return PopupMenuButton<String>(
        onSelected: onRoute,
        itemBuilder: (context) => [
          for (final option in options)
            PopupMenuItem(
                value: option['route'], child: Text(option['label']!)),
        ],
        child: SizedBox(
          height: 56,
          child: Center(child: Text(label)),
        ),
      );
    }
    return ListTile(
      title: Text(label),
      trailing: const Icon(Icons.tune_outlined),
      onTap: () => _open(context),
    );
  }
}
