import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/assistant/presentation/smart_guide_sheet.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/driver/data/driver_repository.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';
import 'package:unicgp/features/home/data/home_repository.dart';
import 'package:unicgp/features/home/domain/home_models.dart';
import 'package:unicgp/features/mall/domain/product.dart';
import 'package:unicgp/features/mall/presentation/product_image.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _noticeIndex = 0;

  Future<void> _refresh() async {
    ref.invalidate(memberProfileProvider);
    ref.invalidate(noticesProvider);
    ref.invalidate(driverAccessProvider);
    try {
      await Future.wait<Object?>([
        ref.read(memberProfileProvider.future),
        ref.read(noticesProvider.future),
        ref.read(driverAccessProvider.future),
      ]);
    } on Object {
      // Each section keeps its own error state after a refresh.
    }
  }

  Widget _noticeSection(AsyncValue<List<Notice>> notices) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          '平台动态',
          trailing: notices.valueOrNull?.isNotEmpty == true
              ? Text('${_noticeIndex + 1}/${notices.valueOrNull!.length}')
              : null,
        ),
        const SizedBox(height: 12),
        notices.when(
          loading: () => const SizedBox(height: 160, child: LoadingView()),
          error: (_, __) => const SizedBox(
            height: 224,
            child: MessageView(
              icon: Icons.cloud_off_outlined,
              title: '动态暂时加载失败',
              message: '下拉重试',
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const SizedBox(
                height: 224,
                child: MessageView(
                  icon: Icons.campaign_outlined,
                  title: '暂无平台公告',
                  message: '有新动态时会显示在这里',
                ),
              );
            }
            final index = _noticeIndex.clamp(0, items.length - 1);
            return AppAnimatedSwitch(
              child: _NoticeCard(
                key: ValueKey(items[index].id),
                notice: items[index],
                onPrevious:
                    index > 0 ? () => setState(() => _noticeIndex--) : null,
                onNext: index < items.length - 1
                    ? () => setState(() => _noticeIndex++)
                    : null,
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(noticesProvider);
    const primary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppAnimatedSwitch(child: _ActiveParcelHero()),
        SizedBox(height: 20),
        _QuickServices(),
        SizedBox(height: 20),
        _SeasonalProducts(),
        SizedBox(height: 16),
        _DriverEntry(),
      ],
    );
    final secondary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [const _FavoriteProducts(), _noticeSection(notices)],
    );
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'assistant-home',
        tooltip: '智能导购',
        onPressed: () => showSmartGuide(context),
        icon: const Icon(Icons.auto_awesome),
        label: const Text('AI导购'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
                sliver: SliverToBoxAdapter(
                  child: ContentContainer(
                    child: Column(
                      children: [
                        const _HomeHeader(),
                        const SizedBox(height: 20),
                        if (AppBreakpoints.isWide(context))
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Expanded(flex: 7, child: primary),
                              const SizedBox(width: 24),
                              Expanded(flex: 5, child: secondary),
                            ],
                          )
                        else
                          Column(children: [primary, secondary]),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(demoStoreProvider).unreadCount;
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.route, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('乡邮智联', style: Theme.of(context).textTheme.titleLarge),
              Text('农产品 · 班次 · 自提',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        IconButton(
          tooltip: '消息',
          onPressed: () => context.push('/notifications'),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            child: const Icon(Icons.notifications_outlined),
          ),
        ),
      ],
    );
  }
}

class _ActiveParcelHero extends ConsumerWidget {
  const _ActiveParcelHero();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final store = ref.watch(demoStoreProvider);
    if (auth.status != AuthStatus.authenticated ||
        auth.session?.role != AppRole.customer) {
      return const AppHero(
        emphasized: false,
        title: '本地鲜货，按班次自提',
        subtitle: '选商品、看班次，知道何时何地取货',
      );
    }
    final shopping = store.productOrders
        .where(
          (order) => order.status != 2 && order.status != 3,
        )
        .toList();
    if (shopping.isNotEmpty) {
      final order = shopping.first;
      return AppHero(
        emphasized: false,
        leading: AppStatusChip(
          order.statusName,
          icon: Icons.shopping_bag_outlined,
        ),
        title: order.productName,
        subtitle:
            '${order.statusName} · ${order.pickupStation ?? order.address}',
        bottom: Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push('/shopping-order/${order.orderNo}'),
            icon: const Icon(Icons.arrow_forward),
            label: const Text('查看订单与自提'),
          ),
        ),
      );
    }
    final active = store.cargoOrders.where((item) => item.status != 4).toList();
    if (active.isEmpty) {
      return const AppHero(
        emphasized: false,
        title: '今天想买什么？',
        subtitle: '从附近农户选购，查看班次和自提点',
      );
    }
    final order = active.first;
    final nextStop =
        order.legs.isEmpty ? order.deliveryStation : order.legs.first.to;
    return AppHero(
      emphasized: false,
      leading: Row(
        children: [
          AppStatusChip('运输中', icon: Icons.local_shipping_outlined),
          const Spacer(),
          Text(
            order.orderNo,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      title: order.eta,
      subtitle: '下一站 · $nextStop',
      bottom: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: order.status / 4,
              semanticsLabel: '包裹运输进度',
              minHeight: 6,
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
              valueColor:
                  AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.vehiclePlate} · ${order.driverName}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              InkWell(
                onTap: () => context.push('/parcel/${order.orderNo}'),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      Text(
                        '查看进度',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.primary),
                      ),
                      Icon(
                        Icons.arrow_forward,
                        color: Theme.of(context).colorScheme.primary,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickServices extends ConsumerWidget {
  const _QuickServices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        _ServiceButton(
          icon: Icons.storefront_outlined,
          label: '商城',
          onTap: () => context.go('/mall'),
        ),
        _ServiceButton(
          icon: Icons.shopping_cart_outlined,
          label: '购物车',
          onTap: () => context.push('/cart'),
        ),
        _ServiceButton(
          icon: Icons.receipt_long_outlined,
          label: '订单',
          onTap: () => context.go('/parcel'),
        ),
        _ServiceButton(
          icon: Icons.auto_awesome,
          label: 'AI导购',
          onTap: () => showSmartGuide(context),
        ),
      ],
    );
  }
}

class _ServiceButton extends StatelessWidget {
  const _ServiceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.outlineVariant.withValues(alpha: 0.65),
                    ),
                  ),
                  child: Icon(icon, color: colors.primary, size: 25),
                ),
                const SizedBox(height: 8),
                Text(label, style: Theme.of(context).textTheme.labelLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SeasonalProducts extends ConsumerWidget {
  const _SeasonalProducts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final items = store.seasonalProducts.take(2).toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          '时令好物',
          trailing: TextButton.icon(
            onPressed: () => context.push('/preferences'),
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('偏好'),
          ),
        ),
        const SizedBox(height: 8),
        AppAnimatedSwitch(
          child: AppListGroup(
            key: ValueKey(store.tastePreference),
            children: [
              for (final product in items)
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ProductImage(
                      image: product.image,
                      height: 64,
                      width: 64,
                    ),
                  ),
                  title: Text(product.name),
                  subtitle: Text(
                    '${product.fromVillage ?? '产地直发'} · ${product.badge ?? '班车载运'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    '¥${product.price?.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  onTap: () => context.push('/product/${product.id}'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FavoriteProducts extends ConsumerWidget {
  const _FavoriteProducts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    if (store.favoriteProductIds.isEmpty) return const SizedBox.shrink();
    final favorites = store.products
        .where((item) => store.favoriteProductIds.contains(item.id))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('我的收藏', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 12),
            TextButton(
              onPressed: () => context.go('/mall'),
              child: const Text('查看全部'),
            ),
          ],
        ),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: favorites.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) =>
                _FavoriteCard(product: favorites[index]),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: AppCard(
        padding: 0,
        onTap: () => context.push('/product/${product.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child:
                  ProductImage(image: product.image, height: 104, width: 160),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    '¥${product.price?.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary),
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

class _DriverEntry extends ConsumerWidget {
  const _DriverEntry();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(driverAccessProvider);
    return access.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (DriverProfile? driver) {
        if (driver == null) return const SizedBox.shrink();
        return AppCard(
          onTap: () => context.push('/driver'),
          child: Row(
            children: [
              const Icon(Icons.local_shipping_outlined, size: 30),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '司机工作区 · ${driver.name}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        );
      },
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.notice,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final Notice notice;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.campaign_outlined, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  notice.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          if (notice.content?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(notice.content!, maxLines: 3, overflow: TextOverflow.ellipsis),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
