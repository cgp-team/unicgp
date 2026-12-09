import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/assistant/presentation/checkout_assistant.dart';
import 'package:unicgp/features/assistant/presentation/smart_guide_sheet.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/domain/product.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialQuantity = 1,
  });

  final int productId;
  final int initialQuantity;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.initialQuantity;
  }

  void _buy(Product product) {
    final auth = ref.read(authControllerProvider);
    if (auth.status != AuthStatus.authenticated) {
      context.push(
        '/login?from=${Uri.encodeComponent('/product/${product.id}')}',
        extra: _quantity,
      );
      return;
    }
    if (auth.session?.role != AppRole.customer) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('购买商品需要客户账号'),
          action: SnackBarAction(
            label: '切换',
            onPressed: () => context.push(
              '/login?from=${Uri.encodeComponent('/product/${product.id}')}',
              extra: _quantity,
            ),
          ),
        ),
      );
      return;
    }
    final store = ref.read(demoStoreProvider);
    var submitting = false;
    var address =
        store.addresses.firstWhere((item) => item.isDefault).fullAddress;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('确认订单', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                CheckoutAssistant(
                  fresh: RegExp('蔬菜|脆李|莲蓬').hasMatch(product.name),
                  route: store.routeFor(product),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ProductImage(
                        image: product.image,
                        height: 72,
                        width: 72,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '$_quantity 件 · ¥${((product.price ?? 0) * _quantity).toStringAsFixed(2)}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: address,
                  decoration: const InputDecoration(labelText: '收货地址'),
                  items: [
                    for (final item in store.addresses)
                      DropdownMenuItem(
                        value: item.fullAddress,
                        child: Text(item.fullAddress),
                      ),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => address = value ?? address),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: submitting
                      ? null
                      : () {
                          setSheetState(() => submitting = true);
                          try {
                            final order = store.placeProductOrder(
                              product,
                              _quantity,
                              address,
                            );
                            Navigator.of(sheetContext).pop();
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    Icon(Icons.check_circle_outline),
                                    SizedBox(width: 8),
                                    Text('订单已提交'),
                                  ],
                                ),
                              ),
                            );
                            this
                                .context
                                .push('/shopping-order/${order.orderNo}');
                          } on StateError {
                            setSheetState(() => submitting = false);
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('库存或购买数量已变化，请调整后重试'),
                              ),
                            );
                          }
                        },
                  icon: const Icon(Icons.check),
                  label: const Text('提交订单'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    final matches = store.products.where((item) => item.id == widget.productId);
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('商品已下架')),
      );
    }
    final product = matches.first;
    final favorite = store.favoriteProductIds.contains(product.id);
    final colors = Theme.of(context).colorScheme;
    final wide = AppBreakpoints.isWide(context);
    final gallery = _ProductGallery(product: product, wide: wide);
    final details = _ProductDetails(
      product: product,
      quantity: _quantity,
      onDecrease: _quantity > 1 ? () => setState(() => _quantity--) : null,
      onIncrease: _quantity < (product.stock ?? 1)
          ? () => setState(() => _quantity++)
          : null,
    );
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'assistant-product-${product.id}',
        tooltip: '商品助手',
        onPressed: () => showSmartGuide(context, product: product),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('问商品'),
      ),
      extendBodyBehindAppBar: !wide,
      appBar: AppBar(
        backgroundColor: wide ? null : Colors.transparent,
        foregroundColor: wide ? null : Colors.white,
        systemOverlayStyle: wide ? null : SystemUiOverlayStyle.light,
        flexibleSpace: wide
            ? null
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.56),
                      Colors.black.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
        title: wide ? const Text('商品详情') : null,
        actions: [
          IconButton(
            tooltip: favorite ? '取消收藏' : '收藏',
            onPressed: () => store.toggleFavorite(product.id),
            style: wide
                ? null
                : IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.2),
                  ),
            icon: AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.state),
              child: Icon(
                favorite ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(favorite),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: wide
            ? const EdgeInsets.fromLTRB(24, 8, 24, 112)
            : const EdgeInsets.only(bottom: 104),
        children: [
          ContentContainer(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 11, child: gallery),
                      const SizedBox(width: 36),
                      Expanded(flex: 10, child: details),
                    ],
                  )
                : Column(children: [gallery, details]),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: Align(
          alignment: Alignment.centerRight,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 440 : 560),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '合计',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      Text(
                        '¥${((product.price ?? 0) * _quantity).toStringAsFixed(2)}',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: colors.primary),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        (product.stock ?? 0) > 0 ? () => _buy(product) : null,
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('立即购买'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductGallery extends StatelessWidget {
  const _ProductGallery({required this.product, required this.wide});

  final Product product;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final image = Semantics(
      container: true,
      button: true,
      label: '放大商品图片',
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => Dialog.fullscreen(
            backgroundColor: Colors.black,
            child: Stack(
              children: [
                Center(
                  child: InteractiveViewer(
                    child: ProductImage(
                      image: product.image,
                      height: MediaQuery.sizeOf(dialogContext).height,
                      width: MediaQuery.sizeOf(dialogContext).width,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                SafeArea(
                  child: IconButton(
                    tooltip: '关闭大图',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon:
                        const Icon(Icons.close, color: Colors.white, size: 30),
                  ),
                ),
              ],
            ),
          ),
        ),
        child: Stack(
          children: [
            Hero(
              tag: 'product-image-${product.id}',
              child:
                  ProductImage(image: product.image, height: wide ? 500 : 340),
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.48),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.zoom_out_map,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!wide) return image;
    return ClipRRect(borderRadius: BorderRadius.circular(20), child: image);
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({
    required this.product,
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  final Product product;
  final int quantity;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.all(AppBreakpoints.isWide(context) ? 8 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.badge?.isNotEmpty == true) ...[
            AppStatusChip(product.badge!),
            const SizedBox(height: 16),
          ],
          Text(product.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  product.fromVillage ?? '产地未标注',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '¥${product.price?.toStringAsFixed(2) ?? '--'} / ${product.unit ?? '件'}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: colors.primary,
                ),
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _ProductService(Icons.home_outlined, '产地直发'),
              _ProductService(Icons.directions_bus_outlined, '班车载运'),
              _ProductService(Icons.check_circle_outline, '新鲜到家'),
            ],
          ),
          const SizedBox(height: 28),
          const Divider(),
          const SizedBox(height: 12),
          Text('商品介绍', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            product.description ?? '',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text('购买数量', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              IconButton(
                tooltip: '减少数量',
                onPressed: onDecrease,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              AppAnimatedSwitch(
                child: Text(
                  '$quantity',
                  key: ValueKey(quantity),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: '增加数量',
                onPressed: onIncrease,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '库存 ${product.stock ?? '--'} 件',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _ProductService extends StatelessWidget {
  const _ProductService(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
