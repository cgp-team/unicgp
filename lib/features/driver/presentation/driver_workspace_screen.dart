import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:unicgp/core/platform/harmony_control.dart';
import 'package:unicgp/core/platform/harmony_dialogs.dart';
import 'package:unicgp/core/theme/app_theme.dart';
import 'package:unicgp/core/widgets/app_components.dart';
import 'package:unicgp/core/widgets/responsive.dart';
import 'package:unicgp/core/widgets/state_views.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/data/driver_repository.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';
import 'package:unicgp/features/driver/presentation/delivery_proof_sheet.dart';

class DriverWorkspaceScreen extends ConsumerWidget {
  const DriverWorkspaceScreen({super.key});

  Future<bool> _confirmLogout(BuildContext context) async {
    final native = await HarmonyDialogs.confirm(
      title: '退出司机账号？',
      message: '退出后可重新使用司机账号进入工作台。',
      confirmLabel: '退出登录',
      cancelLabel: '继续工作',
    );
    if (native != null) return native;
    if (!context.mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('退出司机账号？'),
            content: const Text('退出后可重新使用司机账号进入工作台。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('继续工作'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('退出登录'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(driverWorkspaceProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('司机工作台'),
        actions: [
          IconButton(
            tooltip: '设置',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.tune_outlined),
          ),
          IconButton(
            tooltip: '退出登录',
            onPressed: () async {
              if (await _confirmLogout(context)) {
                await ref.read(authControllerProvider.notifier).logout();
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(driverWorkspaceProvider);
          try {
            await ref.read(driverWorkspaceProvider.future);
          } on Object {
            // The error view offers another explicit retry.
          }
        },
        child: workspace.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: 320,
                child: MessageView(
                  icon: Icons.cloud_off_outlined,
                  title: '工作台暂时不可用',
                  message: '请稍后重试',
                  actionLabel: '重新加载',
                  onAction: () => ref.invalidate(driverWorkspaceProvider),
                ),
              ),
            ],
          ),
          data: (data) => _WorkspaceView(workspace: data),
        ),
      ),
    );
  }
}

class _WorkspaceView extends ConsumerWidget {
  const _WorkspaceView({required this.workspace});

  final DriverWorkspace workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(demoStoreProvider);
    final tasks =
        store.cargoOrders.where((item) => item.status != 4).take(2).toList();
    final shoppingTasks = store.productOrders
        .where(
          (item) => item.statusName == '待交接' || item.statusName == '运输中',
        )
        .toList();
    final shift = workspace.shifts.isEmpty ? null : workspace.shifts.first;
    final colors = Theme.of(context).colorScheme;
    final primary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.local_shipping_outlined,
                  size: 28,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workspace.profile.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${workspace.profile.plateNo} · 货舱 ${workspace.profile.cargoCapacity} 件',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _DriverMenu(),
        if (shift != null) ...[
          const SizedBox(height: 20),
          _CurrentShiftHero(shift: shift),
        ],
      ],
    );
    final secondary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('待办货物'),
        const SizedBox(height: 12),
        for (final order in shoppingTasks) ...[
          _ShoppingActionCard(order: order),
          const SizedBox(height: 12),
        ],
        for (final order in tasks) ...[
          _CargoActionCard(order: order),
          const SizedBox(height: 12),
        ],
        if (workspace.shifts.length > 1) ...[
          const SizedBox(height: 12),
          const SectionTitle('后续班次'),
          const SizedBox(height: 12),
          for (final item in workspace.shifts.skip(1)) ...[
            _ShiftCard(shift: item),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
    final wide = AppBreakpoints.isWide(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        ContentContainer(
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: primary),
                    const SizedBox(width: 24),
                    Expanded(flex: 5, child: secondary),
                  ],
                )
              : Column(
                  children: [primary, const SizedBox(height: 24), secondary]),
        ),
      ],
    );
  }
}

class _DriverMenu extends StatelessWidget {
  const _DriverMenu();

  @override
  Widget build(BuildContext context) {
    if (Platform.operatingSystem == 'ohos') {
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: AppCard(
            padding: 0,
            child: HarmonyControl(
              kind: 'menu',
              label: '工作工具',
              options: const [
                {'label': '排班', 'route': '/driver/routes'},
                {'label': '收益', 'route': '/driver/earnings'},
                {'label': '交接', 'route': '/driver/handovers'},
                {'label': '消息', 'route': '/notifications'},
              ],
              onRoute: (route) => context.push(route),
            ),
          ),
        ),
      );
    }
    return AppCard(
      padding: 4,
      child: Row(
        children: [
          _menu(context, Icons.route, '排班', '/driver/routes'),
          _menu(context, Icons.payments_outlined, '收益', '/driver/earnings'),
          _menu(context, Icons.handshake_outlined, '交接', '/driver/handovers'),
          _menu(context, Icons.notifications_outlined, '消息', '/notifications'),
        ],
      ),
    );
  }

  Widget _menu(
      BuildContext context, IconData icon, String label, String route) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(route),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Icon(icon, size: 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _departureTime(DriverShift shift) {
  final value = shift.plannedDepartureTime;
  if (value == null || value.isEmpty) return '--:--';
  return value.length >= 5 ? value.substring(0, 5) : value;
}

class _CurrentShiftHero extends ConsumerWidget {
  const _CurrentShiftHero({required this.shift});

  final DriverShift shift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final status = shift.status ?? 0;
    final nextStop = status == 0
        ? shift.stops.firstOrNull?.stationName ?? '站点待确认'
        : status == 1 && shift.stops.length > 1
            ? shift.stops[1].stationName
            : shift.stops.lastOrNull?.stationName ?? '站点待确认';
    return AppAnimatedSwitch(
      child: AppHero(
        key: ValueKey('${shift.shiftId}-${shift.status}'),
        emphasized: false,
        leading: Row(
          children: [
            AppStatusChip(shift.statusName ?? '班次待确认'),
            const Spacer(),
            Text(
              _departureTime(shift),
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ],
        ),
        title: shift.routeName ?? shift.shiftCode,
        subtitle: '${shift.shiftCode} · ${shift.stops.length} 个站点',
        bottom: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (status / 2).clamp(0.0, 1.0),
                semanticsLabel: '班次进度',
                minHeight: 6,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(colors.primary),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  status == 2
                      ? Icons.flag_outlined
                      : Icons.location_on_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        status == 0
                            ? '起点'
                            : status == 1
                                ? '下一站'
                                : '终点',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        nextStop,
                        textAlign: TextAlign.end,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (status < 2) ...[
              const SizedBox(height: 16),
              _DriverActionButton(
                label: status == 0 ? '发车' : '完成班次',
                icon: status == 0 ? Icons.play_arrow : Icons.flag_outlined,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                confirmTitle: status == 1 ? '确认完成本次班次？' : null,
                confirmMessage: '完成后将记录本次班次已到达终点。',
                onAction: () async {
                  await Future<void>.delayed(
                    AppMotion.duration(context, AppMotion.state),
                  );
                  if (!context.mounted) return false;
                  ref.read(demoStoreProvider).advanceShift(shift.shiftId);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(status == 0 ? '班次已发车' : '班次已完成')),
                  );
                  return true;
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShoppingActionCard extends ConsumerWidget {
  const _ShoppingActionCard({required this.order});

  final ProductOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arriving = order.statusName == '运输中';
    final action = arriving ? '确认到站' : '确认装车';
    return AppCard(
      key: ValueKey('shopping-driver-${order.orderNo}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '购物订单 · ${order.productName}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              AppStatusChip(order.statusName),
            ],
          ),
          const SizedBox(height: 8),
          Text(order.orderNo),
          Text('${order.pickupStation ?? order.address} · ${order.quantity}件'),
          const SizedBox(height: 12),
          _DriverActionButton(
            icon: arriving
                ? Icons.location_on_outlined
                : Icons.inventory_2_outlined,
            label: action,
            onAction: () async {
              final evidence = await showDeliveryProofSheet(
                context,
                title: arriving ? '到站确认' : '装车确认',
                action: action,
              );
              if (evidence == null || !context.mounted) return false;
              ref.read(demoStoreProvider).advanceCargo(
                    order.orderNo,
                    evidence: evidence,
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(arriving ? '到站已确认' : '装车已确认')),
              );
              return true;
            },
          ),
        ],
      ),
    );
  }
}

class _CargoActionCard extends ConsumerWidget {
  const _CargoActionCard({required this.order});

  final CargoOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('${order.cargoName} · ${order.itemCount}件',
                      style: Theme.of(context).textTheme.titleMedium)),
              AppStatusChip(order.statusName),
            ],
          ),
          const SizedBox(height: 8),
          Text('${order.pickupStation} → ${order.deliveryStation}'),
          const SizedBox(height: 12),
          _DriverActionButton(
            icon:
                order.status < 2 ? Icons.inventory_2_outlined : Icons.done_all,
            label: order.status < 2 ? '确认装车' : '确认妥投',
            onAction: () async {
              final delivery = order.status >= 2;
              final evidence = await showDeliveryProofSheet(
                context,
                title: delivery ? '妥投确认' : '装车确认',
                action: delivery ? '确认妥投' : '确认装车',
              );
              if (evidence == null || !context.mounted) return false;
              ref.read(demoStoreProvider).advanceCargo(
                    order.orderNo,
                    evidence: evidence,
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(delivery ? '妥投已确认' : '装车已确认')),
              );
              return true;
            },
          ),
        ],
      ),
    );
  }
}

class _ShiftCard extends ConsumerWidget {
  const _ShiftCard({required this.shift});

  final DriverShift shift;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(shift.routeName ?? shift.shiftCode,
                      style: Theme.of(context).textTheme.titleMedium)),
              AppStatusChip(shift.statusName ?? '状态未知'),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(_departureTime(shift)),
              Text(shift.shiftCode),
              if (shift.loadedCount != null) Text('已装 ${shift.loadedCount} 件'),
              if (shift.plannedDurationMinutes != null)
                Text('${shift.plannedDurationMinutes} 分钟'),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < shift.stops.length; index++)
                Chip(
                  avatar: Text('${shift.stops[index].sequenceNo ?? index + 1}'),
                  label: Text(shift.stops[index].stationName),
                ),
            ],
          ),
          if ((shift.status ?? 0) < 2) ...[
            const SizedBox(height: 12),
            _DriverActionButton(
              icon: shift.status == 0 ? Icons.play_arrow : Icons.flag_outlined,
              label: shift.status == 0 ? '发车' : '完成班次',
              confirmTitle: shift.status == 1 ? '确认完成本次班次？' : null,
              confirmMessage: '完成后将记录本次班次已到达终点。',
              onAction: () async {
                await Future<void>.delayed(
                  AppMotion.duration(context, AppMotion.state),
                );
                if (!context.mounted) return false;
                ref.read(demoStoreProvider).advanceShift(shift.shiftId);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(shift.status == 0 ? '班次已发车' : '班次已完成')),
                );
                return true;
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _DriverActionButton extends StatefulWidget {
  const _DriverActionButton({
    required this.label,
    required this.icon,
    required this.onAction,
    this.confirmTitle,
    this.confirmMessage,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final IconData icon;
  final Future<bool> Function() onAction;
  final String? confirmTitle;
  final String? confirmMessage;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  State<_DriverActionButton> createState() => _DriverActionButtonState();
}

class _DriverActionButtonState extends State<_DriverActionButton> {
  bool _busy = false;
  bool _success = false;
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  Future<void> _haptic(int milliseconds) async {
    final nativeResult = await HarmonyDialogs.vibrate(milliseconds);
    if (nativeResult != null) return;
    final feedback = milliseconds <= 25
        ? HapticFeedback.selectionClick()
        : HapticFeedback.lightImpact();
    unawaited(feedback.catchError((_) {}));
  }

  Future<void> _handlePress() async {
    if (_busy || _success) return;
    setState(() => _busy = true);
    if (widget.confirmTitle != null) {
      final nativeResult = await HarmonyDialogs.confirm(
        title: widget.confirmTitle!,
        message: widget.confirmMessage ?? '',
        confirmLabel: '确认完成',
        cancelLabel: '再检查一下',
      );
      if (!mounted) return;
      final confirmed = nativeResult ??
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              icon: const Icon(Icons.flag_outlined),
              title: Text(widget.confirmTitle!),
              content: Text(widget.confirmMessage ?? ''),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('再检查一下'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('确认完成'),
                ),
              ],
            ),
          );
      if (confirmed != true || !mounted) {
        if (mounted) setState(() => _busy = false);
        return;
      }
    }
    await _haptic(25);
    final applied = await widget.onAction();
    if (!applied || !mounted) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    await _haptic(100);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _success = true;
    });
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(
      AppMotion.duration(context, const Duration(milliseconds: 650)),
      () {
        if (mounted) setState(() => _success = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: AppButton(
        label: widget.label,
        icon: widget.icon,
        success: _success,
        style: FilledButton.styleFrom(
          backgroundColor: widget.backgroundColor,
          foregroundColor: widget.foregroundColor,
        ),
        onPressed: _busy || _success ? null : _handlePress,
      ),
    );
  }
}
