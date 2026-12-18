import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/features/assistant/presentation/smart_guide_sheet.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/domain/product.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

enum _ProductCategory { all, fruit, eggs, tea, pantry, local }

class MallScreen extends ConsumerStatefulWidget {
  const MallScreen({super.key, this.favoritesOnly = false});

  final bool favoritesOnly;

  @override
  ConsumerState<MallScreen> createState() => _MallScreenState();
}

class _MallScreenState extends ConsumerState<MallScreen> {
  final _searchController = TextEditingController();
  _ProductCategory _category = _ProductCategory.all;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matches(Product product, DemoStore store) {
    if (_favoritesOnly && !store.favoriteProductIds.contains(product.id)) {
      return false;
    }
    if (!_matchesCategory(product)) return false;
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return '${product.name} ${product.fromVillage ?? ''} ${product.description ?? ''}'
        .toLowerCase()
        .contains(query);
  }

  bool _matchesCategory(Product product) {
    final name = product.name;
    return switch (_category) {
      _ProductCategory.all => true,
      _ProductCategory.fruit => RegExp('果|李|桃|橙|柚|莲蓬').hasMatch(name),
      _ProductCategory.eggs => RegExp('蛋|鸡|鸭').hasMatch(name),
      _ProductCategory.tea => name.contains('茶'),
      _ProductCategory.pantry => RegExp('粉|面|核桃|坚果|花生|栗|腊').hasMatch(name),
      _ProductCategory.local => RegExp('火锅|榨菜|桃片|米花|小面|腊肉').hasMatch(name),
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    if (widget.favoritesOnly) _favoritesOnly = true;
    final products =
        store.products.where((item) => _matches(item, store)).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'assistant-mall',
        tooltip: '智能导购',
        onPressed: () => showSmartGuide(context),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('AI导购'),
      ),
      appBar: AppBar(
        title: Text(_favoritesOnly ? '我的收藏' : '山货商城'),
        actions: [
          IconButton(
            tooltip: '购物车',
            onPressed: () => context.push('/cart'),
            icon: Badge(
              isLabelVisible: store.cartCount > 0,
              label: Text('${store.cartCount}'),
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
          IconButton(
            tooltip: _favoritesOnly ? '显示全部' : '只看收藏',
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            icon: Icon(_favoritesOnly ? Icons.favorite : Icons.favorite_border),
          ),
        ],
      ),
      body: ContentContainer(
        maxWidth: 1240,
        fill: true,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: '搜索山货或产地',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final item in const [
                    (_ProductCategory.all, '全部'),
                    (_ProductCategory.fruit, '水果'),
                    (_ProductCategory.eggs, '禽蛋'),
                    (_ProductCategory.tea, '茶叶'),
                    (_ProductCategory.pantry, '干货'),
                    (_ProductCategory.local, '地方特色'),
                  ]) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(item.$2),
                        selected: _category == item.$1,
                        onSelected: (_) => setState(() => _category = item.$1),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AppAnimatedSwitch(
                child: products.isEmpty
                    ? MessageView(
                        key: const ValueKey('empty-products'),
                        icon: _favoritesOnly
                            ? Icons.favorite_border
                            : Icons.search_off,
                        title: _favoritesOnly ? '还没有收藏商品' : '没有找到相关商品',
                        message: '换个关键词或分类看看。',
                      )
                    : GridView.builder(
                        key: ValueKey(
                            '$_category-$_favoritesOnly-${_searchController.text}'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 104),
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 240,
                          mainAxisExtent: 312 *
                              (MediaQuery.textScalerOf(context).scale(14) / 14),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: products.length,
                        itemBuilder: (context, index) =>
                            _ProductCard(product: products[index]),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final favorite = store.favoriteProductIds.contains(product.id);
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/product/${product.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 154,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'product-image-${product.id}',
                    child: ProductImage(image: product.image, height: 154),
                  ),
                  if (product.badge?.isNotEmpty == true)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(product.badge!,
                            style: Theme.of(context).textTheme.labelSmall),
                      ),
                    ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: IconButton(
                      tooltip: favorite ? '取消收藏' : '收藏',
                      onPressed: () => store.toggleFavorite(product.id),
                      icon: AnimatedSwitcher(
                        duration: AppMotion.duration(context, AppMotion.state),
                        child: Icon(
                          favorite ? Icons.favorite : Icons.favorite_border,
                          key: ValueKey(favorite),
                          color:
                              favorite ? colors.error : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(42),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(product.fromVillage ?? '产地未标注',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            '¥${product.price?.toStringAsFixed(2)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: colors.primary, fontSize: 21),
                          ),
                        ),
                        Text('/ ${product.unit ?? '件'}',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    if (product.stock != null)
                      Text(
                        product.stock! <= 10 ? '仅剩 ${product.stock} 件' : '有货',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: product.stock! <= 10
                                  ? colors.error
                                  : colors.onSurfaceVariant,
                            ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
