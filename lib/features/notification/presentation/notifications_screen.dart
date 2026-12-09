import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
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
      body: ListView.separated(
        padding: AppBreakpoints.contentPadding(context),
        itemCount: store.notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = store.notifications[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: item.isRead
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : Theme.of(context).colorScheme.primaryContainer,
                child: Icon(item.title.contains('到站')
                    ? Icons.directions_bus
                    : Icons.notifications_outlined),
              ),
              title: Text(item.title),
              subtitle: Text('${item.body}\n${item.time}'),
              isThreeLine: true,
              trailing: item.isRead ? null : const Icon(Icons.circle, size: 10),
              onTap: () {
                store.markNotificationRead(item.id);
                final no = item.orderNo;
                if (no == null) return;
                if (no.startsWith('HY')) {
                  context.push('/parcel/$no');
                } else {
                  context.push('/shopping-order/$no');
                }
              },
            ),
          );
        },
      ),
    );
  }
}
