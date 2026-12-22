import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/platform/system_share.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/image_preview.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/assistant/presentation/smart_guide_sheet.dart';
import 'package:unicgp/features/assistant/presentation/traceability_card.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/commerce/data/commerce_repository.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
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
  late String _variantId;

  @override
  void initState() {
    super.initState();
    final product = ref
        .read(demoStoreProvider)
        .products
        .where((item) => item.id == widget.productId)
        .firstOrNull;
    final variant = product?.availableVariants.firstOrNull;
    _variantId = variant?.id ?? 'default';
    _quantity = variant != null &&
            variant.stock > 0 &&
            widget.initialQuantity > variant.stock
        ? variant.stock
        : widget.initialQuantity;
  }

  void _addToCart(Product product, {required bool checkout}) {
    final store = ref.read(demoStoreProvider);
    final variant =
        product.variantById(_variantId) ?? product.availableVariants.first;
    try {
      store.addToCart(product, variantId: variant.id, quantity: _quantity);
      if (!checkout) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name}已加入购物车'),
            action: SnackBarAction(
              label: '查看',
              onPressed: () => context.push('/cart'),
            ),
          ),
        );
        return;
      }
      final auth = ref.read(authControllerProvider);
      if (auth.status == AuthStatus.authenticated &&
          auth.session?.role == AppRole.customer) {
        context.push('/checkout');
      } else {
        context.push('/login?from=%2Fcheckout', extra: true);
      }
    } on StateError catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message.toString())),
      );
    }
  }

  void _showTraceability(Product product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: TraceabilityCard(product: product),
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
    final variant =
        product.variantById(_variantId) ?? product.availableVariants.first;
    final favorite = store.favoriteProductIds.contains(product.id);
    final colors = Theme.of(context).colorScheme;
    final wide = AppBreakpoints.isWide(context);
    final gallery = _ProductGallery(product: product, wide: wide);
    final details = _ProductDetails(
      product: product,
      variant: variant,
      deliveryText: _deliveryText(store, product),
      quantity: _quantity,
      onVariantChanged: (value) => setState(() {
        _variantId = value;
        _quantity = 1;
      }),
      onDecrease: _quantity > 1 ? () => setState(() => _quantity--) : null,
      onIncrease:
          _quantity < variant.stock ? () => setState(() => _quantity++) : null,
    );
    return Scaffold(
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
            tooltip: '查看溯源',
            onPressed: () => _showTraceability(product),
            icon: const Icon(Icons.verified_outlined),
          ),
          ShareTextButton(
            text: '乡邮智联 · ${product.name}\n'
                '${product.fromVillage ?? '产地待确认'} · '
                '¥${variant.price.toStringAsFixed(2)} / ${variant.unit}',
          ),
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
            constraints: BoxConstraints(maxWidth: wide ? 560 : 640),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('合计',
                          style: Theme.of(context).textTheme.labelMedium),
                      Text(
                        '¥${(variant.price * _quantity).toStringAsFixed(2)}',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: colors.primary),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: OutlinedButton.icon(
                    onPressed: variant.stock > 0
                        ? () => _addToCart(product, checkout: false)
                        : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(96, 48),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                    label: const Text('加购'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: variant.stock > 0
                        ? () => _addToCart(product, checkout: true)
                        : null,
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('去结算'),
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
        onTap: () {
          final path = product.image;
          if (path != null) {
            showImagePreview(
              context,
              image: AssetImage(path),
              heroTag: 'product-image-${product.id}',
              label: product.name,
            );
          }
        },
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
                child: const Icon(Icons.zoom_out_map,
                    color: Colors.white, size: 22),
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
    required this.variant,
    required this.deliveryText,
    required this.quantity,
    required this.onVariantChanged,
    required this.onDecrease,
    required this.onIncrease,
  });

  final Product product;
  final ProductVariant variant;
  final String deliveryText;
  final int quantity;
  final ValueChanged<String> onVariantChanged;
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
              Icon(Icons.location_on_outlined,
                  size: 18, color: colors.onSurfaceVariant),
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
            '¥${variant.price.toStringAsFixed(2)} / ${variant.unit}',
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
              _ProductService(Icons.directions_bus_outlined, '班次可达'),
              _ProductService(Icons.inventory_2_outlined, '批次可查'),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      deliveryText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Text('商品介绍', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(product.description ?? '',
              style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          Text('商品规格', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButton<String>(
            value: variant.id,
            isExpanded: true,
            items: [
              for (final option in product.availableVariants)
                DropdownMenuItem(
                  value: option.id,
                  child: Text(
                      '${option.label} · ¥${option.price.toStringAsFixed(2)}'),
                ),
            ],
            onChanged: (value) {
              if (value != null) onVariantChanged(value);
            },
          ),
          const SizedBox(height: 8),
          Text(
              '批次 ${batchDisplayName(variant.batchId)} · 库存 ${variant.stock} ${variant.unit}'),
          const SizedBox(height: 16),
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
          Text(
            '演示商品与班次，实际供货以农户确认为准。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.help_outline),
            title: const Text('常见问题'),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('什么时候采摘？'),
                subtitle: Text(product.harvestInfo ?? '由农户接单后确认采摘与备货时间。'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('如何保存和取货？'),
                subtitle: Text(
                    '本站演示取货期限为到站后${product.pickupHours}小时，具体保存方式以商品批次说明为准。'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('能否承诺无农药或坏果包赔？'),
                subtitle: Text('没有检测记录或明确售后规则时不作承诺，请以溯源与售后信息为准。'),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showSmartGuide(context),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('打开统一导购'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _deliveryText(DemoStore store, Product product) {
  final route = store.routeFor(product);
  if (route == null) return '暂无可确认班次，请以自提点现场规则为准';
  try {
    final service = nextService(route, DateTime.now());
    final cutoff =
        '${service.cutoff.hour.toString().padLeft(2, '0')}:${service.cutoff.minute.toString().padLeft(2, '0')}';
    final arrival =
        '${service.arrival.hour.toString().padLeft(2, '0')}:${service.arrival.minute.toString().padLeft(2, '0')}';
    final date = DateTime.parse(service.date);
    return '${route.destination}自提 · ${date.month}月${date.day}日 $cutoff 截单 / $arrival 到站 · 到站后 ${product.pickupHours} 小时内取货';
  } on StateError {
    return '${route.destination}自提 · 当前没有可确认的可达班次';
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
