import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';

enum _MessageFilter { all, unread, cargo, shopping }

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsState();
}

class _NotificationsState extends ConsumerState<NotificationsScreen> {
  _MessageFilter _filter = _MessageFilter.all;

  Iterable<NoticeEntry> _visibleMessages(DemoStore store) {
    return store.notifications.where((item) {
      final orderNo = item.orderNo;
      return switch (_filter) {
        _MessageFilter.all => true,
        _MessageFilter.unread => !item.isRead,
        _MessageFilter.cargo => orderNo?.startsWith('HY') == true,
        _MessageFilter.shopping => orderNo?.startsWith('SC') == true ||
            orderNo?.startsWith('ZH') == true,
      };
    });
  }

  void _openMessage(NoticeEntry item) {
    final store = ref.read(demoStoreProvider);
    store.markNotificationRead(item.id);
    final no = item.orderNo;
    if (no == null) return;
    if (no.startsWith('HY') &&
        store.cargoOrders.any((order) => order.orderNo == no)) {
      context.push('/parcel/$no');
    } else if ((no.startsWith('SC') || no.startsWith('ZH')) &&
        store.productOrders.any((order) => order.orderNo == no)) {
      context.push('/shopping-order/$no');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('关联订单不存在或已移除')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(demoStoreProvider);
    final messages = _visibleMessages(store).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('消息'),
        actions: [
          TextButton(
            onPressed: store.unreadCount == 0
                ? null
                : () {
                    store.markAllNotificationsRead();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('已全部标为已读')),
                    );
                  },
            child: const Text('全部已读'),
          ),
        ],
      ),
      body: ContentContainer(
        maxWidth: 840,
        fill: true,
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                children: [
                  for (final (filter, label) in const [
                    (_MessageFilter.all, '全部'),
                    (_MessageFilter.unread, '未读'),
                    (_MessageFilter.cargo, '寄件'),
                    (_MessageFilter.shopping, '购物'),
                  ]) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: AppAnimatedSwitch(
                child: messages.isEmpty
                    ? MessageView(
                        key: ValueKey(_filter),
                        icon: _filter == _MessageFilter.unread
                            ? Icons.mark_email_read_outlined
                            : Icons.notifications_none,
                        title: _filter == _MessageFilter.unread
                            ? '没有未读消息'
                            : '这个分类还没有消息',
                        message: '订单和班次有新进展时会显示在这里。',
                      )
                    : ListView.separated(
                        key: ValueKey(_filter),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: messages.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = messages[index];
                          return _MessageCard(
                            item: item,
                            onTap: () => _openMessage(item),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.item, required this.onTap});

  final NoticeEntry item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final orderNo = item.orderNo;
    final isCargo = orderNo?.startsWith('HY') == true;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: item.isRead
              ? colors.surfaceContainerHighest
              : colors.primaryContainer,
          child: Icon(
            orderNo == null
                ? Icons.notifications_outlined
                : isCargo
                    ? Icons.local_shipping_outlined
                    : Icons.shopping_bag_outlined,
          ),
        ),
        title: Text(item.title),
        subtitle: Text('${item.body}\n${item.time}'),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!item.isRead) ...[
              Icon(Icons.circle, size: 10, color: colors.primary),
              if (orderNo != null) const SizedBox(width: 8),
            ],
            if (orderNo != null) const Icon(Icons.chevron_right, size: 20),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
