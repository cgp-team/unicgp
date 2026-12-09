import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';

class HarmonyCardData {
  const HarmonyCardData({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.nextStop,
    required this.eta,
    required this.route,
    required this.orderNo,
    required this.hasTask,
  });

  factory HarmonyCardData.fromStore(DemoStore store, AppRole? role) {
    if (role == AppRole.driver) {
      for (final shift in store.shifts) {
        if ((shift.status ?? 0) < 2) return HarmonyCardData.shift(shift);
      }
    } else if (role == AppRole.customer) {
      for (final order in store.cargoOrders) {
        if (order.status != 4) return HarmonyCardData.cargo(order);
      }
    }
    return const HarmonyCardData(
      title: '掌上客货邮',
      subtitle: '暂无进行中的运单',
      status: '查看包裹',
      nextStop: '有新的寄件后，可在这里查看进度',
      eta: '',
      route: 'parcel',
      orderNo: '',
      hasTask: false,
    );
  }

  factory HarmonyCardData.cargo(CargoOrder order) {
    final nextStop =
        order.legs.where((leg) => leg.status != '已完成').firstOrNull?.to;
    return HarmonyCardData(
      title: order.cargoName,
      subtitle: order.statusName,
      status: '查看运单',
      nextStop: nextStop ?? order.deliveryStation,
      eta: order.status == 0 ? '班次分配后显示' : order.eta,
      route: 'parcel',
      orderNo: order.orderNo,
      hasTask: true,
    );
  }

  factory HarmonyCardData.shift(DriverShift shift) {
    final status = shift.status ?? 0;
    final nextStop = status == 0
        ? shift.stops.firstOrNull?.stationName
        : shift.stops.length > 1
            ? shift.stops[1].stationName
            : shift.stops.lastOrNull?.stationName;
    final departure = shift.plannedDepartureTime ?? '';
    return HarmonyCardData(
      title: shift.routeName ?? shift.shiftCode,
      subtitle: '${shift.shiftCode} · ${shift.statusName ?? '班次待确认'}',
      status: '查看班次',
      nextStop: nextStop ?? '站点待确认',
      eta: status == 0 && departure.length >= 5
          ? '计划 ${departure.substring(0, 5)} 发车'
          : '在途班次',
      route: 'driver',
      orderNo: '',
      hasTask: true,
    );
  }

  final String title;
  final String subtitle;
  final String status;
  final String nextStop;
  final String eta;
  final String route;
  final String orderNo;
  final bool hasTask;

  Map<String, Object> toMap() => {
        'title': title,
        'subtitle': subtitle,
        'status': status,
        'nextStop': nextStop,
        'eta': eta,
        'route': route,
        'orderNo': orderNo,
        'hasTask': hasTask,
      };
}

String? harmonyDeepLinkRoute(Uri uri) {
  if (uri.scheme != 'cgp') return null;
  switch (uri.host) {
    case 'parcel':
      final orderNo = uri.queryParameters['orderNo']?.trim() ?? '';
      if (orderNo.isNotEmpty) {
        if (orderNo.length > 64 ||
            !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(orderNo)) {
          return null;
        }
        return '/parcel/$orderNo';
      }
      return '/parcel?tab=query';
    case 'send':
      return '/send';
    case 'driver':
      return '/driver';
  }
  return null;
}

String? harmonyTargetRoute(String target, String orderNo) {
  if (target == 'parcel' && orderNo.isNotEmpty) {
    return harmonyDeepLinkRoute(Uri(
      scheme: 'cgp',
      host: 'parcel',
      queryParameters: {'orderNo': orderNo},
    ));
  }
  return harmonyDeepLinkRoute(Uri(scheme: 'cgp', host: target));
}
