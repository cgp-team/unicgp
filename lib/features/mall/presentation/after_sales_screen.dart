import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/assistant/data/evidence_picker.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

class AfterSalesScreen extends ConsumerStatefulWidget {
  const AfterSalesScreen({
    super.key,
    required this.orderNo,
    this.picker = const EvidencePicker(),
  });

  final String orderNo;
  final EvidencePicker picker;

  @override
  ConsumerState<AfterSalesScreen> createState() => _AfterSalesScreenState();
}

class _AfterSalesScreenState extends ConsumerState<AfterSalesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  String _reason = '坏果/腐损';
  String? _imagePath;
  bool _picking = false;
  bool _submitting = false;

  @override
  void dispose() {
    _description.dispose();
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

  void _submit() {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      ref.read(demoStoreProvider).submitAfterSales(
            orderNo: widget.orderNo,
            reason: _reason,
            description: _description.text,
            imagePath: _imagePath,
          );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('售后申请已提交')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/shopping-order/${widget.orderNo}');
      }
    } on StateError catch (error) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    final matches =
        store.productOrders.where((item) => item.orderNo == widget.orderNo);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('订单不存在')),
      );
    }
    final order = matches.first;
    final existing = store.afterSalesFor(widget.orderNo);
    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? '申请售后' : '售后详情'),
      ),
      body: existing != null
          ? ListView(
              padding: AppBreakpoints.contentPadding(context, maxWidth: 680),
              children: [_SubmittedRequest(request: existing)],
            )
          : ListView(
              padding: AppBreakpoints.contentPadding(context, maxWidth: 680),
              children: [
                AppHero(
                  emphasized: false,
                  leading: const AppStatusChip(
                    '售后服务',
                    icon: Icons.support_agent,
                  ),
                  title: order.productName,
                  subtitle: '订单 ${order.orderNo}',
                ),
                const SizedBox(height: 20),
                Text('问题类型', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final reason in const ['坏果/腐损', '数量不符', '质量问题', '其他'])
                      ChoiceChip(
                        label: Text(reason),
                        selected: _reason == reason,
                        onSelected: (_) => setState(() => _reason = reason),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: '问题描述',
                      hintText: '请描述商品状态、数量和收到时间',
                    ),
                    validator: (value) =>
                        value?.trim().isEmpty == true ? '请填写问题描述' : null,
                  ),
                ),
                if (widget.picker.supported) ...[
                  const SizedBox(height: 20),
                  Text('图片凭证（可选）',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  if (_imagePath != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(
                        File(_imagePath!),
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox(
                          height: 120,
                          child:
                              Center(child: Icon(Icons.broken_image_outlined)),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _picking ? null : _pickImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(_imagePath == null ? '选择图片' : '更换图片'),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: const Icon(Icons.check),
                  label: const Text('提交售后申请'),
                ),
              ],
            ),
    );
  }
}

class _SubmittedRequest extends StatelessWidget {
  const _SubmittedRequest({required this.request});

  final AfterSalesRequest request;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppHero(
          emphasized: false,
          leading: AppStatusChip(request.status, icon: Icons.support_agent),
          title: request.reason,
          subtitle: '订单 ${request.orderNo}',
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('问题描述', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Text(request.description),
                if (request.imagePath != null) ...[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(request.imagePath!),
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
