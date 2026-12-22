import 'package:unicgp/features/commerce/domain/commerce_models.dart';

export 'package:unicgp/features/commerce/domain/commerce_models.dart'
    show DeliveryRoute;

class TrackingEvent {
  const TrackingEvent(this.time, this.title, this.description);

  final String time;
  final String title;
  final String description;

  Map<String, dynamic> toJson() => {
        'time': time,
        'title': title,
        'description': description,
      };

  factory TrackingEvent.fromJson(Map<String, dynamic> json) => TrackingEvent(
        json['time']?.toString() ?? '',
        json['title']?.toString() ?? '',
        json['description']?.toString() ?? '',
      );
}

class TransportLeg {
  const TransportLeg(this.from, this.to, this.vehicle, this.status);

  final String from;
  final String to;
  final String vehicle;
  final String status;

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'vehicle': vehicle,
        'status': status,
      };

  factory TransportLeg.fromJson(Map<String, dynamic> json) => TransportLeg(
        json['from']?.toString() ?? '',
        json['to']?.toString() ?? '',
        json['vehicle']?.toString() ?? '',
        json['status']?.toString() ?? '',
      );
}

class OrderEvidence {
  const OrderEvidence({
    required this.imagePath,
    required this.note,
    required this.time,
  });

  final String? imagePath;
  final String note;
  final String time;

  Map<String, dynamic> toJson() => {
        'imagePath': imagePath,
        'note': note,
        'time': time,
      };

  factory OrderEvidence.fromJson(Map<String, dynamic> json) => OrderEvidence(
        imagePath: json['imagePath']?.toString(),
        note: json['note']?.toString() ?? '',
        time: json['time']?.toString() ?? '',
      );
}

class CargoOrder {
  CargoOrder({
    required this.orderNo,
    required this.cargoName,
    required this.receiver,
    required this.receiverMobile,
    required this.pickupStation,
    required this.deliveryStation,
    required this.weightKg,
    required this.itemCount,
    required this.fee,
    required this.status,
    required this.statusName,
    required this.vehiclePlate,
    required this.driverName,
    required this.eta,
    required this.timeline,
    required this.legs,
    this.cargoType = '普通货物',
    this.volumeM3,
    this.isFresh = false,
    this.photoPath,
    this.loadingEvidence,
    this.deliveryEvidence,
  });

  final String orderNo;
  final String cargoName;
  final String receiver;
  final String receiverMobile;
  final String pickupStation;
  final String deliveryStation;
  final double weightKg;
  final int itemCount;
  final double fee;
  int status;
  String statusName;
  final String vehiclePlate;
  final String driverName;
  final String eta;
  final List<TrackingEvent> timeline;
  final List<TransportLeg> legs;
  final String cargoType;
  final double? volumeM3;
  final bool isFresh;
  final String? photoPath;
  OrderEvidence? loadingEvidence;
  OrderEvidence? deliveryEvidence;

  Map<String, dynamic> toJson() => {
        'orderNo': orderNo,
        'cargoName': cargoName,
        'receiver': receiver,
        'receiverMobile': receiverMobile,
        'pickupStation': pickupStation,
        'deliveryStation': deliveryStation,
        'weightKg': weightKg,
        'itemCount': itemCount,
        'fee': fee,
        'status': status,
        'statusName': statusName,
        'vehiclePlate': vehiclePlate,
        'driverName': driverName,
        'eta': eta,
        'timeline': [for (final event in timeline) event.toJson()],
        'legs': [for (final leg in legs) leg.toJson()],
        'cargoType': cargoType,
        'volumeM3': volumeM3,
        'isFresh': isFresh,
        'photoPath': photoPath,
        'loadingEvidence': loadingEvidence?.toJson(),
        'deliveryEvidence': deliveryEvidence?.toJson(),
      };

  factory CargoOrder.fromJson(Map<String, dynamic> json) => CargoOrder(
        orderNo: json['orderNo']?.toString() ?? '',
        cargoName: json['cargoName']?.toString() ?? '',
        receiver: json['receiver']?.toString() ?? '',
        receiverMobile: json['receiverMobile']?.toString() ?? '',
        pickupStation: json['pickupStation']?.toString() ?? '',
        deliveryStation: json['deliveryStation']?.toString() ?? '',
        weightKg: (json['weightKg'] as num? ?? 0).toDouble(),
        itemCount: (json['itemCount'] as num? ?? 0).toInt(),
        fee: (json['fee'] as num? ?? 0).toDouble(),
        status: (json['status'] as num? ?? 0).toInt(),
        statusName: json['statusName']?.toString() ?? '待分配',
        vehiclePlate: json['vehiclePlate']?.toString() ?? '待分配',
        driverName: json['driverName']?.toString() ?? '待分配',
        eta: json['eta']?.toString() ?? '',
        timeline: [
          for (final event in (json['timeline'] as List? ?? const []))
            TrackingEvent.fromJson(Map<String, dynamic>.from(event as Map)),
        ],
        legs: [
          for (final leg in (json['legs'] as List? ?? const []))
            TransportLeg.fromJson(Map<String, dynamic>.from(leg as Map)),
        ],
        cargoType: json['cargoType']?.toString() ?? '普通货物',
        volumeM3: (json['volumeM3'] as num?)?.toDouble(),
        isFresh: json['isFresh'] == true,
        photoPath: json['photoPath']?.toString(),
        loadingEvidence: json['loadingEvidence'] == null
            ? null
            : OrderEvidence.fromJson(
                Map<String, dynamic>.from(json['loadingEvidence'] as Map),
              ),
        deliveryEvidence: json['deliveryEvidence'] == null
            ? null
            : OrderEvidence.fromJson(
                Map<String, dynamic>.from(json['deliveryEvidence'] as Map),
              ),
      );
}

class ProductOrder {
  ProductOrder({
    required this.orderNo,
    required this.productId,
    required this.productName,
    required this.image,
    required this.quantity,
    required this.amount,
    required this.address,
    required this.status,
    required this.statusName,
    required this.timeline,
    this.bundleItems = const [],
    this.shippingFee = 0,
    this.bundleProductIds = const [],
    this.bundleQuantities = const {},
    this.afterSalesStatus,
    this.items = const [],
    this.farmerSuborders = const [],
    this.paymentStatus = '演示支付',
    this.routeId,
    this.serviceDate,
    this.pickupStation,
    this.pickup,
    this.shipments = const [],
    this.reservationExpiresAt,
    this.refundId,
    this.stockReleased = false,
    this.capacityReserved = false,
    this.loadingEvidence,
    this.deliveryEvidence,
    this.shiftId,
  });

  final String orderNo;
  final int productId;
  final String productName;
  final String? image;
  final int quantity;
  final double amount;
  final String address;
  int status;
  String statusName;
  final List<TrackingEvent> timeline;
  final List<String> bundleItems;
  final double shippingFee;
  final List<int> bundleProductIds;
  final Map<int, int> bundleQuantities;
  String? afterSalesStatus;
  List<PurchaseItem> items;
  List<FarmerSubOrder> farmerSuborders;
  String paymentStatus;
  String? routeId;
  String? serviceDate;
  String? pickupStation;
  PickupCredential? pickup;
  final List<ShipmentQuote> shipments;
  DateTime? reservationExpiresAt;
  String? refundId;
  bool stockReleased;
  bool capacityReserved;
  OrderEvidence? loadingEvidence;
  OrderEvidence? deliveryEvidence;
  int? shiftId;

  Map<String, dynamic> toJson() => {
        'orderNo': orderNo,
        'productId': productId,
        'productName': productName,
        'image': image,
        'quantity': quantity,
        'amount': amount,
        'address': address,
        'status': status,
        'statusName': statusName,
        'timeline': [for (final event in timeline) event.toJson()],
        'bundleItems': bundleItems,
        'shippingFee': shippingFee,
        'bundleProductIds': bundleProductIds,
        'bundleQuantities': bundleQuantities.map(
          (key, value) => MapEntry(key.toString(), value),
        ),
        'afterSalesStatus': afterSalesStatus,
        'items': [for (final item in items) item.toJson()],
        'farmerSuborders': [
          for (final order in farmerSuborders) order.toJson()
        ],
        'paymentStatus': paymentStatus,
        'routeId': routeId,
        'serviceDate': serviceDate,
        'pickupStation': pickupStation,
        'pickup': pickup?.toJson(),
        'shipments': [for (final shipment in shipments) shipment.toJson()],
        'reservationExpiresAt': reservationExpiresAt?.toIso8601String(),
        'refundId': refundId,
        'stockReleased': stockReleased,
        'capacityReserved': capacityReserved,
        'loadingEvidence': loadingEvidence?.toJson(),
        'deliveryEvidence': deliveryEvidence?.toJson(),
        'shiftId': shiftId,
      };

  factory ProductOrder.fromJson(Map<String, dynamic> json) => ProductOrder(
        orderNo: json['orderNo'].toString(),
        productId: (json['productId'] as num? ?? 0).toInt(),
        productName: json['productName']?.toString() ?? '商品订单',
        image: json['image']?.toString(),
        quantity: (json['quantity'] as num? ?? 0).toInt(),
        amount: (json['amount'] as num? ?? 0).toDouble(),
        address: json['address']?.toString() ?? '',
        status: (json['status'] as num? ?? 0).toInt(),
        statusName: json['statusName']?.toString() ?? '待支付',
        timeline: [
          for (final event in (json['timeline'] as List? ?? const []))
            TrackingEvent.fromJson(Map<String, dynamic>.from(event as Map)),
        ],
        bundleItems: [
          for (final item in (json['bundleItems'] as List? ?? const []))
            item.toString(),
        ],
        shippingFee: (json['shippingFee'] as num? ?? 0).toDouble(),
        bundleProductIds: [
          for (final id in (json['bundleProductIds'] as List? ?? const []))
            (id as num).toInt(),
        ],
        bundleQuantities: {
          for (final entry
              in (json['bundleQuantities'] as Map? ?? const {}).entries)
            int.parse(entry.key.toString()): (entry.value as num).toInt(),
        },
        afterSalesStatus: json['afterSalesStatus']?.toString(),
        items: [
          for (final item in (json['items'] as List? ?? const []))
            PurchaseItem.fromJson(Map<String, dynamic>.from(item as Map)),
        ],
        farmerSuborders: [
          for (final order in (json['farmerSuborders'] as List? ?? const []))
            FarmerSubOrder.fromJson(Map<String, dynamic>.from(order as Map)),
        ],
        paymentStatus: json['paymentStatus']?.toString() ?? '演示支付',
        routeId: json['routeId']?.toString(),
        serviceDate: json['serviceDate']?.toString(),
        pickupStation: json['pickupStation']?.toString(),
        pickup: json['pickup'] == null
            ? null
            : PickupCredential.fromJson(
                Map<String, dynamic>.from(json['pickup'] as Map),
              ),
        shipments: [
          for (final item in (json['shipments'] as List? ?? const []))
            ShipmentQuote.fromJson(Map<String, dynamic>.from(item as Map)),
        ],
        reservationExpiresAt: DateTime.tryParse(
          json['reservationExpiresAt']?.toString() ?? '',
        ),
        refundId: json['refundId']?.toString(),
        stockReleased: json['stockReleased'] == true,
        capacityReserved: json['capacityReserved'] == true,
        loadingEvidence: json['loadingEvidence'] == null
            ? null
            : OrderEvidence.fromJson(
                Map<String, dynamic>.from(json['loadingEvidence'] as Map),
              ),
        deliveryEvidence: json['deliveryEvidence'] == null
            ? null
            : OrderEvidence.fromJson(
                Map<String, dynamic>.from(json['deliveryEvidence'] as Map),
              ),
        shiftId: (json['shiftId'] as num?)?.toInt(),
      );
}

class AfterSalesRequest {
  AfterSalesRequest({
    required this.id,
    required this.orderNo,
    required this.reason,
    required this.description,
    required this.status,
    this.imagePath,
    this.amount = 0,
    this.resolutionNote,
  });

  final int id;
  final String orderNo;
  final String reason;
  final String description;
  String status;
  final String? imagePath;
  final double amount;
  String? resolutionNote;

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderNo': orderNo,
        'reason': reason,
        'description': description,
        'status': status,
        'imagePath': imagePath,
        'amount': amount,
        'resolutionNote': resolutionNote,
      };

  factory AfterSalesRequest.fromJson(Map<String, dynamic> json) =>
      AfterSalesRequest(
        id: (json['id'] as num).toInt(),
        orderNo: json['orderNo'].toString(),
        reason: json['reason']?.toString() ?? '其他',
        description: json['description']?.toString() ?? '',
        status: json['status']?.toString() ?? '处理中',
        imagePath: json['imagePath']?.toString(),
        amount: (json['amount'] as num? ?? 0).toDouble(),
        resolutionNote: json['resolutionNote']?.toString(),
      );
}

class BusVehicle {
  const BusVehicle(this.plate, this.nextStop, this.etaMinutes, this.loadStatus);

  final String plate;
  final String nextStop;
  final int etaMinutes;
  final String loadStatus;
}

class BusLine {
  const BusLine(this.name, this.from, this.to, this.stops, this.vehicles);

  final String name;
  final String from;
  final String to;
  final List<String> stops;
  final List<BusVehicle> vehicles;
}

class AddressEntry {
  AddressEntry(this.id, this.name, this.mobile, this.region, this.detail,
      this.isDefault);

  final int id;
  String name;
  String mobile;
  String region;
  String detail;
  bool isDefault;

  String get fullAddress => '$region$detail';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'mobile': mobile,
        'region': region,
        'detail': detail,
        'isDefault': isDefault,
      };

  factory AddressEntry.fromJson(Map<String, dynamic> json) => AddressEntry(
        (json['id'] as num? ?? 0).toInt(),
        json['name']?.toString() ?? '',
        json['mobile']?.toString() ?? '',
        json['region']?.toString() ?? '',
        json['detail']?.toString() ?? '',
        json['isDefault'] == true,
      );
}

class NoticeEntry {
  NoticeEntry(
      this.id, this.title, this.body, this.time, this.orderNo, this.isRead);

  final int id;
  final String title;
  final String body;
  final String time;
  final String? orderNo;
  bool isRead;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'time': time,
        'orderNo': orderNo,
        'isRead': isRead,
      };

  factory NoticeEntry.fromJson(Map<String, dynamic> json) => NoticeEntry(
        (json['id'] as num).toInt(),
        json['title']?.toString() ?? '',
        json['body']?.toString() ?? '',
        json['time']?.toString() ?? '',
        json['orderNo']?.toString(),
        json['isRead'] == true,
      );
}

class FeedbackEntry {
  FeedbackEntry(this.content, this.time, this.reply);

  final String content;
  final String time;
  final String? reply;

  Map<String, dynamic> toJson() => {
        'content': content,
        'time': time,
        'reply': reply,
      };

  factory FeedbackEntry.fromJson(Map<String, dynamic> json) => FeedbackEntry(
        json['content']?.toString() ?? '',
        json['time']?.toString() ?? '',
        json['reply']?.toString(),
      );
}

class DriverHandover {
  DriverHandover(
    this.id,
    this.orderNo,
    this.cargoName,
    this.station,
    this.nextVehicle,
    this.status, {
    this.evidence,
    this.shiftId,
  });

  final int id;
  final String orderNo;
  final String cargoName;
  final String station;
  final String nextVehicle;
  String status;
  OrderEvidence? evidence;
  final int? shiftId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderNo': orderNo,
        'cargoName': cargoName,
        'station': station,
        'nextVehicle': nextVehicle,
        'status': status,
        'evidence': evidence?.toJson(),
        'shiftId': shiftId,
      };

  factory DriverHandover.fromJson(Map<String, dynamic> json) => DriverHandover(
        (json['id'] as num? ?? 0).toInt(),
        json['orderNo']?.toString() ?? '',
        json['cargoName']?.toString() ?? '',
        json['station']?.toString() ?? '',
        json['nextVehicle']?.toString() ?? '',
        json['status']?.toString() ?? '待交接',
        evidence: json['evidence'] == null
            ? null
            : OrderEvidence.fromJson(
                Map<String, dynamic>.from(json['evidence'] as Map),
              ),
        shiftId: (json['shiftId'] as num?)?.toInt(),
      );
}
