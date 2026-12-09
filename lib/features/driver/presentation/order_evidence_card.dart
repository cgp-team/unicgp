import 'dart:io';

import 'package:flutter/material.dart';
import 'package:unicgp/core/widgets/image_preview.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

class OrderEvidenceCard extends StatelessWidget {
  const OrderEvidenceCard({
    super.key,
    required this.title,
    required this.evidence,
    required this.heroTag,
  });

  final String title;
  final OrderEvidence evidence;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    final path = evidence.imagePath;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.fact_check_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  evidence.time,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (evidence.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(evidence.note),
            ],
            if (path != null) ...[
              const SizedBox(height: 12),
              ImagePreviewButton(
                image: FileImage(File(path)),
                heroTag: heroTag,
                label: title,
                height: 180,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
