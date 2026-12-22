String batchDisplayName(String batchId) =>
    batchId == 'default-batch' ? '标准批次（演示）' : batchId;

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.label,
    required this.price,
    required this.unit,
    required this.stock,
    required this.batchId,
  });

  final String id;
  final String label;
  final double price;
  final String unit;
  final int stock;
  final String batchId;

  ProductVariant copyWith({int? stock}) => ProductVariant(
        id: id,
        label: label,
        price: price,
        unit: unit,
        stock: stock ?? this.stock,
        batchId: batchId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'price': price,
        'unit': unit,
        'stock': stock,
        'batchId': batchId,
      };

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
        id: json['id'].toString(),
        label: json['label']?.toString() ?? '标准装',
        price: (json['price'] as num? ?? 0).toDouble(),
        unit: json['unit']?.toString() ?? '件',
        stock: (json['stock'] as num? ?? 0).toInt(),
        batchId: json['batchId']?.toString() ?? 'default-batch',
      );
}

class HarvestBatch {
  const HarvestBatch({
    required this.id,
    required this.label,
    this.harvestedOn,
    this.note = '',
  });

  final String id;
  final String label;
  final String? harvestedOn;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'harvestedOn': harvestedOn,
        'note': note,
      };

  factory HarvestBatch.fromJson(Map<String, dynamic> json) => HarvestBatch(
        id: json['id'].toString(),
        label: json['label']?.toString() ?? '默认批次',
        harvestedOn: json['harvestedOn']?.toString(),
        note: json['note']?.toString() ?? '',
      );
}

class CartEntry {
  const CartEntry({
    required this.productId,
    required this.variantId,
    required this.quantity,
  });

  final int productId;
  final String variantId;
  final int quantity;

  String get key => '$productId:$variantId';

  CartEntry copyWith({String? variantId, int? quantity}) => CartEntry(
        productId: productId,
        variantId: variantId ?? this.variantId,
        quantity: quantity ?? this.quantity,
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'variantId': variantId,
        'quantity': quantity,
      };

  factory CartEntry.fromJson(Map<String, dynamic> json) => CartEntry(
        productId: (json['productId'] as num).toInt(),
        variantId: json['variantId']?.toString() ?? 'default',
        quantity: (json['quantity'] as num? ?? 1).toInt(),
      );
}

class PurchaseItem {
  const PurchaseItem({
    required this.productId,
    required this.variantId,
    required this.productName,
    required this.image,
    required this.specification,
    required this.unitPrice,
    required this.unit,
    required this.quantity,
    required this.farmerId,
    required this.farmerName,
    required this.routeId,
    required this.batchId,
    required this.pickupHours,
  });

  final int productId;
  final String variantId;
  final String productName;
  final String? image;
  final String specification;
  final double unitPrice;
  final String unit;
  final int quantity;
  final int farmerId;
  final String farmerName;
  final String routeId;
  final String batchId;
  final int pickupHours;

  double get total => unitPrice * quantity;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'variantId': variantId,
        'productName': productName,
        'image': image,
        'specification': specification,
        'unitPrice': unitPrice,
        'unit': unit,
        'quantity': quantity,
        'farmerId': farmerId,
        'farmerName': farmerName,
        'routeId': routeId,
        'batchId': batchId,
        'pickupHours': pickupHours,
      };

  factory PurchaseItem.fromJson(Map<String, dynamic> json) => PurchaseItem(
        productId: (json['productId'] as num).toInt(),
        variantId: json['variantId']?.toString() ?? 'default',
        productName: json['productName']?.toString() ?? '商品',
        image: json['image']?.toString(),
        specification: json['specification']?.toString() ?? '标准装',
        unitPrice: (json['unitPrice'] as num? ?? 0).toDouble(),
        unit: json['unit']?.toString() ?? '件',
        quantity: (json['quantity'] as num? ?? 1).toInt(),
        farmerId: (json['farmerId'] as num? ?? 3).toInt(),
        farmerName: json['farmerName']?.toString() ?? '演示农户',
        routeId: json['routeId']?.toString() ?? '',
        batchId: json['batchId']?.toString() ?? 'default-batch',
        pickupHours: (json['pickupHours'] as num? ?? 48).toInt(),
      );
}

class FarmerSubOrder {
  FarmerSubOrder({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.items,
    this.status = pending,
  });

  static const pending = '待确认';
  static const preparing = '备货中';
  static const ready = '待交接';
  static const rejected = '缺货拒绝';
  static const completed = '已完成';

  final String id;
  final int farmerId;
  final String farmerName;
  final List<PurchaseItem> items;
  String status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'farmerId': farmerId,
        'farmerName': farmerName,
        'items': [for (final item in items) item.toJson()],
        'status': status,
      };

  factory FarmerSubOrder.fromJson(Map<String, dynamic> json) => FarmerSubOrder(
        id: json['id'].toString(),
        farmerId: (json['farmerId'] as num? ?? 3).toInt(),
        farmerName: json['farmerName']?.toString() ?? '演示农户',
        items: [
          for (final item in (json['items'] as List? ?? const []))
            PurchaseItem.fromJson(Map<String, dynamic>.from(item as Map)),
        ],
        status: json['status']?.toString() ?? pending,
      );
}

class DeliveryRoute {
  DeliveryRoute({
    required this.id,
    required this.origin,
    required this.destination,
    required this.cutoffTime,
    required this.arrivalTime,
    required this.fee,
    this.operatingWeekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.serviceDate,
    this.capacity = 0,
    this.reservedCapacity = 0,
    this.extraItemFee = 0,
    this.cancelled = false,
    this.cancelledDates = const [],
    this.dataMode = 'demo',
  });

  final String id;
  final String origin;
  final String destination;
  final String cutoffTime;
  final String arrivalTime;
  final double fee;
  final List<int> operatingWeekdays;
  final String? serviceDate;
  final int capacity;
  int reservedCapacity;
  final double extraItemFee;
  final bool cancelled;
  final List<String> cancelledDates;
  final String dataMode;

  DeliveryRoute copyWith({
    String? origin,
    String? destination,
    String? cutoffTime,
    String? arrivalTime,
    double? fee,
    List<int>? operatingWeekdays,
    String? serviceDate,
    int? capacity,
    double? extraItemFee,
    bool? cancelled,
    List<String>? cancelledDates,
    bool clearServiceDate = false,
  }) =>
      DeliveryRoute(
        id: id,
        origin: origin ?? this.origin,
        destination: destination ?? this.destination,
        cutoffTime: cutoffTime ?? this.cutoffTime,
        arrivalTime: arrivalTime ?? this.arrivalTime,
        fee: fee ?? this.fee,
        operatingWeekdays: operatingWeekdays ?? this.operatingWeekdays,
        serviceDate: clearServiceDate ? null : serviceDate ?? this.serviceDate,
        capacity: capacity ?? this.capacity,
        reservedCapacity: reservedCapacity,
        extraItemFee: extraItemFee ?? this.extraItemFee,
        cancelled: cancelled ?? this.cancelled,
        cancelledDates: cancelledDates ?? this.cancelledDates,
        dataMode: dataMode,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'origin': origin,
        'destination': destination,
        'cutoffTime': cutoffTime,
        'arrivalTime': arrivalTime,
        'fee': fee,
        'operatingWeekdays': operatingWeekdays,
        'serviceDate': serviceDate,
        'capacity': capacity,
        'reservedCapacity': reservedCapacity,
        'extraItemFee': extraItemFee,
        'cancelled': cancelled,
        'cancelledDates': cancelledDates,
        'dataMode': dataMode,
      };

  factory DeliveryRoute.fromJson(Map<String, dynamic> json) => DeliveryRoute(
        id: json['id'].toString(),
        origin: json['origin']?.toString() ?? '',
        destination: json['destination']?.toString() ?? '',
        cutoffTime: json['cutoffTime']?.toString() ?? '',
        arrivalTime: json['arrivalTime']?.toString() ?? '',
        fee: (json['fee'] as num? ?? 0).toDouble(),
        operatingWeekdays: [
          for (final day in (json['operatingWeekdays'] as List? ??
              const [1, 2, 3, 4, 5, 6, 7]))
            (day as num).toInt(),
        ],
        serviceDate: json['serviceDate']?.toString(),
        capacity: (json['capacity'] as num? ?? 0).toInt(),
        reservedCapacity: (json['reservedCapacity'] as num? ?? 0).toInt(),
        extraItemFee: (json['extraItemFee'] as num? ?? 0).toDouble(),
        cancelled: json['cancelled'] == true,
        cancelledDates: [
          for (final day in (json['cancelledDates'] as List? ?? const []))
            day.toString(),
        ],
        dataMode: json['dataMode']?.toString() ?? 'demo',
      );
}

class ShipmentQuote {
  const ShipmentQuote({
    required this.route,
    required this.serviceDate,
    required this.cutoff,
    required this.arrival,
    required this.itemCount,
    required this.fee,
  });

  final DeliveryRoute route;
  final String serviceDate;
  final DateTime cutoff;
  final DateTime arrival;
  final int itemCount;
  final double fee;

  Map<String, dynamic> toJson() => {
        'route': route.toJson(),
        'serviceDate': serviceDate,
        'cutoff': cutoff.toIso8601String(),
        'arrival': arrival.toIso8601String(),
        'itemCount': itemCount,
        'fee': fee,
      };

  factory ShipmentQuote.fromJson(Map<String, dynamic> json) => ShipmentQuote(
        route: DeliveryRoute.fromJson(
          Map<String, dynamic>.from(json['route'] as Map),
        ),
        serviceDate: json['serviceDate'].toString(),
        cutoff: DateTime.parse(json['cutoff'].toString()),
        arrival: DateTime.parse(json['arrival'].toString()),
        itemCount: (json['itemCount'] as num? ?? 0).toInt(),
        fee: (json['fee'] as num? ?? 0).toDouble(),
      );
}

class CommerceQuote {
  const CommerceQuote({
    required this.items,
    required this.shipments,
    required this.subtotal,
    required this.shippingFee,
    required this.warnings,
  });

  final List<PurchaseItem> items;
  final List<ShipmentQuote> shipments;
  final double subtotal;
  final double shippingFee;
  final List<String> warnings;

  double get total => subtotal + shippingFee;
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  int get pickupHours => items.fold(
        48,
        (hours, item) => item.pickupHours < hours ? item.pickupHours : hours,
      );
  bool get sameShipment => shipments.length == 1;
}

class PickupCredential {
  const PickupCredential({
    required this.code,
    required this.expiresAt,
    this.redeemedAt,
  });

  final String code;
  final DateTime expiresAt;
  final DateTime? redeemedAt;

  PickupCredential redeem(DateTime time) => PickupCredential(
        code: code,
        expiresAt: expiresAt,
        redeemedAt: time,
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'expiresAt': expiresAt.toIso8601String(),
        'redeemedAt': redeemedAt?.toIso8601String(),
      };

  factory PickupCredential.fromJson(Map<String, dynamic> json) =>
      PickupCredential(
        code: json['code'].toString(),
        expiresAt: DateTime.parse(json['expiresAt'].toString()),
        redeemedAt: DateTime.tryParse(json['redeemedAt']?.toString() ?? ''),
      );
}

class RefundRequest {
  RefundRequest({
    required this.id,
    required this.orderNo,
    required this.reason,
    required this.description,
    required this.amount,
    required this.previousStatusName,
    this.status = '待审核',
    this.imagePath,
    this.resolutionNote,
  });

  final int id;
  final String orderNo;
  final String reason;
  final String description;
  final double amount;
  final String previousStatusName;
  String status;
  final String? imagePath;
  String? resolutionNote;

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderNo': orderNo,
        'reason': reason,
        'description': description,
        'amount': amount,
        'previousStatusName': previousStatusName,
        'status': status,
        'imagePath': imagePath,
        'resolutionNote': resolutionNote,
      };

  factory RefundRequest.fromJson(Map<String, dynamic> json) => RefundRequest(
        id: (json['id'] as num).toInt(),
        orderNo: json['orderNo'].toString(),
        reason: json['reason']?.toString() ?? '其他',
        description: json['description']?.toString() ?? '',
        amount: (json['amount'] as num? ?? 0).toDouble(),
        previousStatusName: json['previousStatusName']?.toString() ?? '待交接',
        status: json['status']?.toString() ?? '待审核',
        imagePath: json['imagePath']?.toString(),
        resolutionNote: json['resolutionNote']?.toString(),
      );
}
