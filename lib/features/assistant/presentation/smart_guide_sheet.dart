import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/features/assistant/data/speech_input.dart';
import 'package:unicgp/features/assistant/domain/shopping_assistant.dart';
import 'package:unicgp/features/assistant/presentation/traceability_card.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/domain/product.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

Future<void> showSmartGuide(
  BuildContext context, {
  Product? product,
  SpeechInput speechInput = const SpeechInput(),
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (_) => SmartGuideSheet(product: product, speechInput: speechInput),
  );
}

class SmartGuideSheet extends ConsumerStatefulWidget {
  const SmartGuideSheet({
    super.key,
    this.product,
    this.speechInput = const SpeechInput(),
  });

  final Product? product;
  final SpeechInput speechInput;

  @override
  ConsumerState<SmartGuideSheet> createState() => _SmartGuideSheetState();
}

class _SmartGuideSheetState extends ConsumerState<SmartGuideSheet> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <_GuideMessage>[];
  final _assistant = const ShoppingAssistant();
  bool _speechAvailable = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _inputController.addListener(_onInputChanged);
    final product = widget.product;
    _messages.add(
      _GuideMessage(
        text: product == null
            ? '想吃什么、送到哪里、什么时候要，都可以直接告诉我。'
            : '关于${product.name}的采摘、保存、净重和售后，可以直接问。',
      ),
    );
    _checkSpeech();
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _checkSpeech() async {
    final available = await widget.speechInput.isAvailable();
    if (mounted) setState(() => _speechAvailable = available);
  }

  @override
  void dispose() {
    if (_listening) unawaited(widget.speechInput.cancel());
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send([String? preset]) {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty) return;
    final reply = _assistant.answer(
      text,
      catalog: ref.read(demoStoreProvider).products,
      routes: ref.read(demoStoreProvider).deliveryRoutes,
      product: widget.product,
    );
    setState(() {
      _messages.add(_GuideMessage(text: text, fromUser: true));
      _messages.add(
        _GuideMessage(
          text: reply.text,
          products: reply.products,
          bundle: reply.bundle,
          traceability: reply.traceability,
        ),
      );
    });
    _inputController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: AppMotion.duration(context, AppMotion.page),
        curve: AppMotion.curve,
      );
    });
  }

  Future<void> _listen() async {
    if (_listening) {
      setState(() => _listening = false);
      await widget.speechInput.cancel();
      return;
    }
    if (!_speechAvailable) return;
    FocusScope.of(context).unfocus();
    setState(() => _listening = true);
    try {
      final text = await widget.speechInput.listen();
      if (!mounted || !_listening) return;
      setState(() {
        _listening = false;
        if (text?.trim().isNotEmpty == true) _inputController.text = text!;
      });
    } on SpeechInputException catch (error) {
      if (!mounted || !_listening) return;
      setState(() => _listening = false);
      final message = switch (error.code) {
        'permission_denied' => '需要麦克风权限才能使用语音输入',
        'unavailable' => '当前设备没有可用的语音识别服务',
        _ => '暂未听清，请再试一次或改用文字输入',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _openBundle(List<Product> products) {
    ref.read(demoStoreProvider).prepareBundle(products);
    Navigator.of(context).pop();
    final auth = ref.read(authControllerProvider);
    if (auth.status == AuthStatus.authenticated &&
        auth.session?.role == AppRole.customer) {
      context.push('/bundle-checkout');
    } else {
      context.push('/login?from=%2Fbundle-checkout', extra: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final suggestions = product == null
        ? const ['莲蓬后天到南坪', '周末家庭聚餐', '推荐时令山货']
        : const ['什么时候采摘', '是否无农药', '净重含包装吗', '如何保存', '查看溯源'];
    return AnimatedPadding(
      duration: AppMotion.duration(context, AppMotion.state),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      product == null ? '智能导购' : '商品助手',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭助手',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _messages.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _MessageView(
                  message: _messages[index],
                  product: product,
                  onBundle: _openBundle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final suggestion in suggestions)
                    ActionChip(
                      label: Text(suggestion),
                      onPressed: _listening ? null : () => _send(suggestion),
                    ),
                ],
              ),
            ),
            if (_listening)
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Expanded(child: Text('正在聆听，再次点击麦克风可停止')),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      enabled: !_listening,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: product == null ? '输入购物需求' : '输入商品问题',
                      ),
                    ),
                  ),
                  if (widget.speechInput.supported) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: !_speechAvailable
                          ? '当前设备无法使用语音输入'
                          : _listening
                              ? '停止语音输入'
                              : '语音输入',
                      onPressed: _speechAvailable ? _listen : null,
                      icon:
                          Icon(_listening ? Icons.stop_circle : Icons.mic_none),
                    ),
                  ],
                  const SizedBox(width: 4),
                  IconButton.filled(
                    tooltip: '发送',
                    onPressed:
                        _listening || _inputController.text.trim().isEmpty
                            ? null
                            : _send,
                    icon: const Icon(Icons.arrow_upward),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideMessage {
  const _GuideMessage({
    required this.text,
    this.fromUser = false,
    this.products = const [],
    this.bundle = false,
    this.traceability = false,
  });

  final String text;
  final bool fromUser;
  final List<Product> products;
  final bool bundle;
  final bool traceability;
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.message,
    required this.product,
    required this.onBundle,
  });

  final _GuideMessage message;
  final Product? product;
  final ValueChanged<List<Product>> onBundle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppAnimatedSwitch(
      child: Align(
        key: ValueKey('${message.fromUser}-${message.text}'),
        alignment:
            message.fromUser ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: message.fromUser
                      ? colors.primaryContainer
                      : colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: message.fromUser
                      ? null
                      : Border.all(color: colors.outlineVariant),
                ),
                child: Text(message.text),
              ),
              for (final item in message.products)
                _MatchedProduct(
                  product: item,
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/product/${item.id}');
                  },
                ),
              if (message.traceability && product != null)
                TraceabilityCard(product: product!),
              if (message.bundle && message.products.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FilledButton.icon(
                    onPressed: () => onBundle(message.products),
                    icon: const Icon(Icons.playlist_add_check),
                    label: const Text('确认组合清单'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchedProduct extends StatelessWidget {
  const _MatchedProduct({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child:
                    ProductImage(image: product.image, height: 56, width: 56),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name),
                    Text(
                      product.farmerName == null
                          ? product.fromVillage ?? '产地直发'
                          : '${product.fromVillage ?? '产地'} · ${product.farmerName}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '¥${product.price?.toStringAsFixed(2)}',
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
