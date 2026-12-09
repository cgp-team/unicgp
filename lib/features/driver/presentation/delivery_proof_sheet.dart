import 'dart:io';

import 'package:flutter/material.dart';
import 'package:unicgp/core/widgets/image_preview.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

Future<OrderEvidence?> showDeliveryProofSheet(
  BuildContext context, {
  required String title,
  required String action,
  EvidencePicker picker = const EvidencePicker(),
}) {
  return showModalBottomSheet<OrderEvidence>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => _DeliveryProofSheet(
      title: title,
      action: action,
      picker: picker,
    ),
  );
}

class _DeliveryProofSheet extends StatefulWidget {
  const _DeliveryProofSheet({
    required this.title,
    required this.action,
    required this.picker,
  });

  final String title;
  final String action;
  final EvidencePicker picker;

  @override
  State<_DeliveryProofSheet> createState() => _DeliveryProofSheetState();
}

class _DeliveryProofSheetState extends State<_DeliveryProofSheet> {
  final _note = TextEditingController();
  String? _imagePath;
  bool _picking = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final path = await widget.picker.pickImage();
      if (!mounted) return;
      setState(() {
        if (path != null) _imagePath = path;
        _picking = false;
      });
    } on EvidencePickerException {
      if (!mounted) return;
      setState(() => _picking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('图片选择失败，请重试')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              maxLength: 200,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: '现场备注（可选）',
                hintText: '数量、包装或交付情况',
              ),
            ),
            if (widget.picker.supported) ...[
              if (_imagePath != null) ...[
                ImagePreviewButton(
                  image: FileImage(File(_imagePath!)),
                  heroTag: 'driver-proof-${widget.action}',
                  label: '现场照片',
                  height: 180,
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: _picking ? null : _pickImage,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(_imagePath == null ? '添加现场照片' : '更换现场照片'),
              ),
              const SizedBox(height: 16),
            ],
            FilledButton.icon(
              onPressed: _picking
                  ? null
                  : () => Navigator.of(context).pop(
                        OrderEvidence(
                          imagePath: _imagePath,
                          note: _note.text.trim(),
                          time: '刚刚',
                        ),
                      ),
              icon: const Icon(Icons.check),
              label: Text(widget.action),
            ),
          ],
        ),
      ),
    );
  }
}
