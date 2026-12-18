import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/mall/domain/product.dart';

abstract interface class CommerceRepository {
  CommerceQuote quote({
    required List<Product> products,
    required List<CartEntry> cart,
    required List<DeliveryRoute> routes,
    required String pickupStation,
    required DateTime now,
    DateTime? desiredDate,
  });
}

class LocalCommerceRepository implements CommerceRepository {
  const LocalCommerceRepository();

  @override
  CommerceQuote quote({
    required List<Product> products,
    required List<CartEntry> cart,
    required List<DeliveryRoute> routes,
    required String pickupStation,
    required DateTime now,
    DateTime? desiredDate,
  }) {
    if (cart.isEmpty) throw StateError('购物车还是空的');
    if (pickupStation.trim().isEmpty) throw StateError('请选择自提点');
    final grouped = <String, List<PurchaseItem>>{};
    final routeByGroup = <String, DeliveryRoute>{};
    final dateByGroup = <String, String>{};

    for (final entry in cart) {
      final product =
          products.where((item) => item.id == entry.productId).firstOrNull;
      if (product == null) throw StateError('购物车中有商品已下架');
      final variant = product.variantById(entry.variantId);
      if (variant == null) throw StateError('${product.name}的所选规格已变化');
      if (entry.quantity < 1 || entry.quantity > variant.stock) {
        throw StateError(
            '${product.name}库存不足，当前可售${variant.stock}${variant.unit}');
      }
      final route =
          routes.where((item) => item.id == product.routeId).firstOrNull;
      if (route == null) throw StateError('${product.name}暂未配置可达班次');
      if (route.destination != pickupStation) {
        throw StateError('${product.name}不能送达$pickupStation');
      }
      final service = nextService(route, now, desiredDate: desiredDate);
      final group = '${route.id}@${service.date}';
      routeByGroup[group] = route;
      dateByGroup[group] = service.date;
      grouped.putIfAbsent(group, () => []).add(
            PurchaseItem(
              productId: product.id,
              variantId: variant.id,
              productName: product.name,
              image: product.image,
              specification: variant.label,
              unitPrice: variant.price,
              unit: variant.unit,
              quantity: entry.quantity,
              farmerId: product.farmerId,
              farmerName: product.farmerName ?? product.fromVillage ?? '演示农户',
              routeId: route.id,
              batchId: variant.batchId,
              pickupHours: product.pickupHours,
            ),
          );
    }

    final items = [for (final group in grouped.values) ...group];
    final shipments = <ShipmentQuote>[];
    final warnings = <String>[];
    for (final entry in grouped.entries) {
      final route = routeByGroup[entry.key]!;
      final count = entry.value.fold(0, (sum, item) => sum + item.quantity);
      if (route.capacity <= 0) throw StateError('${route.id}尚未配置班次容量');
      if (route.reservedCapacity + count > route.capacity) {
        throw StateError('${route.id}的剩余班次容量不足');
      }
      final service = nextService(route, now, desiredDate: desiredDate);
      final fee = route.fee + route.extraItemFee * (count - 1);
      shipments.add(
        ShipmentQuote(
          route: route,
          serviceDate: dateByGroup[entry.key]!,
          cutoff: service.cutoff,
          arrival: service.arrival,
          itemCount: count,
          fee: fee,
        ),
      );
      final remainingMinutes = service.cutoff.difference(now).inMinutes;
      if (remainingMinutes >= 0 && remainingMinutes <= 30) {
        warnings.add('${route.id}将在$remainingMinutes分钟后截单');
      }
    }
    final subtotal = items.fold<double>(0, (sum, item) => sum + item.total);
    final shipping = shipments.fold<double>(0, (sum, item) => sum + item.fee);
    return CommerceQuote(
      items: items,
      shipments: shipments,
      subtotal: subtotal,
      shippingFee: shipping,
      warnings: warnings,
    );
  }
}

({String date, DateTime cutoff, DateTime arrival}) nextService(
  DeliveryRoute route,
  DateTime now, {
  DateTime? desiredDate,
}) {
  if (route.cancelled) throw StateError('${route.id}已停运');
  final requested = desiredDate == null ? null : _day(desiredDate);
  for (var offset = 0; offset < 45; offset++) {
    final day = requested ?? _day(now).add(Duration(days: offset));
    if (!_matchesSchedule(route, day)) {
      if (requested != null) break;
      continue;
    }
    final cutoff = _atTime(day, route.cutoffTime);
    if (!now.isBefore(cutoff)) {
      if (requested != null || route.serviceDate != null) break;
      continue;
    }
    return (
      date: _isoDate(day),
      cutoff: cutoff,
      arrival: _atTime(day, route.arrivalTime),
    );
  }
  if (requested != null) {
    throw StateError('所选日期没有可用班次，可能未运行或已经截单');
  }
  throw StateError('${route.id}近期没有可确认的班次');
}

bool _matchesSchedule(DeliveryRoute route, DateTime day) {
  if (route.serviceDate != null && route.serviceDate != _isoDate(day)) {
    return false;
  }
  if (route.cancelledDates.contains(_isoDate(day))) return false;
  return route.operatingWeekdays.contains(day.weekday);
}

DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

String _isoDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

DateTime _atTime(DateTime day, String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value);
  if (match == null) throw StateError('班次时间格式无效');
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) throw StateError('班次时间格式无效');
  return DateTime(day.year, day.month, day.day, hour, minute);
}
