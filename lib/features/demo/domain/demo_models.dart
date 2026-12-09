class TrackingEvent {
  const TrackingEvent(this.time, this.title, this.description);

  final String time;
  final String title;
  final String description;
}

class TransportLeg {
  const TransportLeg(this.from, this.to, this.vehicle, this.status);

  final String from;
  final String to;
  final String vehicle;
  final String status;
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
}

class AfterSalesRequest {
  const AfterSalesRequest({
    required this.id,
    required this.orderNo,
    required this.reason,
    required this.description,
    required this.status,
    this.imagePath,
  });

  final int id;
  final String orderNo;
  final String reason;
  final String description;
  final String status;
  final String? imagePath;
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

class DeliveryRoute {
  const DeliveryRoute({
    required this.id,
    required this.origin,
    required this.destination,
    required this.cutoffTime,
    required this.arrivalTime,
    required this.fee,
  });

  final String id;
  final String origin;
  final String destination;
  final String cutoffTime;
  final String arrivalTime;
  final double fee;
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
}

class FeedbackEntry {
  FeedbackEntry(this.content, this.time, this.reply);

  final String content;
  final String time;
  final String? reply;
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
  });

  final int id;
  final String orderNo;
  final String cargoName;
  final String station;
  final String nextVehicle;
  String status;
  OrderEvidence? evidence;
}
