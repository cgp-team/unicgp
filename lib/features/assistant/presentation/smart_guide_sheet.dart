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
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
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
            ? '告诉我商品、日期和自提点。当前使用本地规则导购，先核验库存与班次，再由你确认购买。'
            : '关于${product.name}的规格、批次、保存和售后，可以直接问。',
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
    final store = ref.read(demoStoreProvider);
    final reply = _assistant.answer(
      text,
      catalog: store.products,
      routes: store.deliveryRoutes,
      product: widget.product,
      pickupStation: store.pickupLocation,
    );
    setState(() {
      _messages.add(_GuideMessage(text: text, fromUser: true));
      _messages.add(
        _GuideMessage(
          text: reply.text,
          offers: reply.offers,
          bundle: reply.bundle,
          traceability: reply.traceability,
          groupQuote: reply.groupQuote,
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

  void _openBundle(List<GuideOffer> offers) {
    final store = ref.read(demoStoreProvider);
    try {
      for (final offer in offers) {
        store.addToCart(
          offer.product,
          variantId: offer.variant.id,
          quantity: offer.quantity,
        );
      }
    } on StateError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
      return;
    }
    Navigator.of(context).pop();
    final auth = ref.read(authControllerProvider);
    if (auth.status == AuthStatus.authenticated &&
        auth.session?.role == AppRole.customer) {
      context.push('/checkout');
    } else {
      context.push('/login?from=%2Fcheckout', extra: true);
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
        height: MediaQuery.sizeOf(context).height * 0.66,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product == null ? '智能导购' : '统一导购',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text('本地规则 · 先核验再购买',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
    this.offers = const [],
    this.bundle = false,
    this.traceability = false,
    this.groupQuote,
  });

  final String text;
  final bool fromUser;
  final List<GuideOffer> offers;
  final bool bundle;
  final bool traceability;
  final CommerceQuote? groupQuote;
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.message,
    required this.product,
    required this.onBundle,
  });

  final _GuideMessage message;
  final Product? product;
  final ValueChanged<List<GuideOffer>> onBundle;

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
              for (final offer in message.offers)
                _MatchedOffer(
                  offer: offer,
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/product/${offer.product.id}');
                  },
                ),
              if (message.traceability && product != null)
                TraceabilityCard(product: product!),
              if (message.bundle && message.groupQuote != null) ...[
                const SizedBox(height: 8),
                Text(
                  '共${message.groupQuote!.itemCount}件 · 含运费¥${message.groupQuote!.total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => onBundle(message.offers),
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('确认加购并结算'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchedOffer extends StatelessWidget {
  const _MatchedOffer({required this.offer, required this.onTap});

  final GuideOffer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shipment = offer.shipment;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ProductImage(
                      image: offer.product.image,
                      height: 64,
                      width: 64,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(offer.product.name),
                        Text(
                          '${offer.variant.label} · ${offer.product.farmerName ?? offer.product.fromVillage ?? '演示农户'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                            '可售${offer.variant.stock}${offer.variant.unit} · 批次${batchDisplayName(offer.variant.batchId)}'),
                      ],
                    ),
                  ),
                  Text(
                    '¥${offer.variant.price.toStringAsFixed(2)}',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.primary),
                  ),
                ],
              ),
              const Divider(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${shipment.route.origin} → ${shipment.route.destination}\n'
                  '${_date(shipment.serviceDate)} · ${_time(shipment.cutoff)}截单 · '
                  '预计${_time(shipment.arrival)}到站\n'
                  '数量${offer.quantity} · '
                  '${offer.quantity == 1 ? '运费¥${shipment.fee.toStringAsFixed(2)}' : '运费随组合核验'}'
                  '${shipment.route.dataMode == 'demo' ? ' · 演示班次' : ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _date(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : '${date.month}月${date.day}日';
}

String _time(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
