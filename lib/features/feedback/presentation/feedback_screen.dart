import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final content = _controller.text.trim();
    if (content.isEmpty) return;
    ref.read(demoStoreProvider).addFeedback(content);
    _controller.clear();
    FocusScope.of(context).unfocus();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('反馈已提交')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(demoStoreProvider).feedback;
    return Scaffold(
      appBar: AppBar(title: const Text('意见反馈')),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 720),
        children: [
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: '告诉我们哪里可以做得更好'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _controller.text.trim().isEmpty ? null : _submit,
            icon: const Icon(Icons.send_outlined),
            label: const Text('提交'),
          ),
          const SizedBox(height: 24),
          for (final item in items) ...[
            Card(
              key: ValueKey('${item.time}-${item.content}'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.content),
                    const SizedBox(height: 4),
                    Text(item.time,
                        style: Theme.of(context).textTheme.bodySmall),
                    if (item.reply != null) ...[
                      const Divider(),
                      Text('平台回复：${item.reply}'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
