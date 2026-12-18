import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  void _checkout(BuildContext context, WidgetRef ref) {
    final auth = ref.read(authControllerProvider);
    if (auth.status == AuthStatus.authenticated &&
        auth.session?.role == AppRole.customer) {
      context.push('/checkout');
    } else {
      context.push('/login?from=%2Fcheckout', extra: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    if (store.cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('购物车')),
        body: Center(
          child: MessageView(
            icon: Icons.shopping_cart_outlined,
            title: '购物车还是空的',
            message: '先选择商品规格，再统一核对班次与运费。',
            actionLabel: '去商城选购',
            onAction: () => context.go('/mall'),
          ),
        ),
      );
    }
    final subtotal = store.cart.fold<double>(0, (sum, entry) {
      final product = store.products
          .where((item) => item.id == entry.productId)
          .firstOrNull;
      final variant = product?.variantById(entry.variantId);
      return sum + (variant?.price ?? 0) * entry.quantity;
    });
    return Scaffold(
      appBar: AppBar(
        title: Text('购物车 · ${store.cartCount}件'),
        actions: [
          TextButton(onPressed: store.clearCart, child: const Text('清空')),
        ],
      ),
      body: ListView(
        padding: AppBreakpoints.contentPadding(context, maxWidth: 760),
        children: [
          for (final entry in store.cart) ...[
            _CartItem(entry: entry),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
          Text(
            '商品规格和价格以提交时复核为准，运费按可用班次计算。',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: Align(
          alignment: Alignment.centerRight,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('商品小计',
                          style: Theme.of(context).textTheme.labelMedium),
                      Text(
                        '¥${subtotal.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: FilledButton.icon(
                    onPressed: () => _checkout(context, ref),
                    icon: const Icon(Icons.playlist_add_check),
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

class _CartItem extends ConsumerWidget {
  const _CartItem({required this.entry});

  final CartEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final product =
        store.products.where((item) => item.id == entry.productId).firstOrNull;
    if (product == null) {
      return Card(
        child: ListTile(
          title: const Text('商品已下架'),
          trailing: IconButton(
            tooltip: '移除失效商品',
            onPressed: () => store.removeCartItem(entry.productId),
            icon: const Icon(Icons.delete_outline),
          ),
        ),
      );
    }
    final variant = product.variantById(entry.variantId);
    if (variant == null) {
      return Card(
        child: ListTile(
          title: Text(product.name),
          subtitle: const Text('所选规格已变化，请移除后重新选择'),
          trailing: IconButton(
            tooltip: '移除失效规格',
            onPressed: () => store.removeCartItem(
              entry.productId,
              variantId: entry.variantId,
            ),
            icon: const Icon(Icons.delete_outline),
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child:
                      ProductImage(image: product.image, width: 76, height: 76),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        product.farmerName ?? product.fromVillage ?? '演示农户',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                          '¥${variant.price.toStringAsFixed(2)} / ${variant.unit}'),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '移除${product.name}',
                  onPressed: () => store.removeCartItem(
                    entry.productId,
                    variantId: entry.variantId,
                  ),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    value: variant.id,
                    isExpanded: true,
                    items: [
                      for (final option in product.availableVariants)
                        DropdownMenuItem(
                          value: option.id,
                          child: Text('${option.label} · 库存${option.stock}'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      try {
                        store.updateCartVariant(product.id, variant.id, value);
                      } on StateError catch (error) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.message.toString())),
                        );
                      }
                    },
                  ),
                ),
                IconButton(
                  tooltip: '减少${product.name}数量',
                  onPressed: entry.quantity > 1
                      ? () => store.updateCartQuantity(
                            product.id,
                            variant.id,
                            entry.quantity - 1,
                          )
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('${entry.quantity}'),
                IconButton(
                  tooltip: '增加${product.name}数量',
                  onPressed: entry.quantity < variant.stock
                      ? () => store.updateCartQuantity(
                            product.id,
                            variant.id,
                            entry.quantity + 1,
                          )
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '小计 ¥${(variant.price * entry.quantity).toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
