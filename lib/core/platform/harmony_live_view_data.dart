import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';

Map<String, Object>? harmonyLiveViewData(DemoStore store, AppRole? role) {
  if (role == AppRole.customer) {
    for (final order in store.cargoOrders) {
      if (order.status == 2) return _cargoData(order);
    }
  } else if (role == AppRole.driver) {
    for (final shift in store.shifts) {
      if (shift.status == 1) return _shiftData(shift);
    }
  }
  return const {'id': 0};
}

Map<String, Object> _cargoData(CargoOrder order) {
  final nextStop =
      order.legs.where((leg) => leg.status != '已完成').firstOrNull?.to ??
          order.deliveryStation;
  return {
    'id': _liveViewId(order.orderNo),
    'title': '${order.cargoName} · ${order.statusName}',
    'text': '下一站 $nextStop\n${order.eta}',
    'capsule': order.statusName,
    'nextStop': nextStop,
    'route': 'parcel',
    'orderNo': order.orderNo,
  };
}

Map<String, Object> _shiftData(DriverShift shift) {
  final nextStop = shift.stops.length > 1
      ? shift.stops[1].stationName
      : shift.stops.lastOrNull?.stationName ?? '站点待确认';
  return {
    'id': _liveViewId('driver-${shift.shiftId}'),
    'title': '${shift.shiftCode} · 班次在途',
    'text': '下一站 $nextStop\n${shift.routeName ?? ''}',
    'capsule': '班次在途',
    'nextStop': nextStop,
    'route': 'driver',
    'orderNo': '',
  };
}

int _liveViewId(String value) {
  var hash = 2166136261;
  for (final unit in value.codeUnits) {
    hash = ((hash ^ unit) * 16777619) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}
