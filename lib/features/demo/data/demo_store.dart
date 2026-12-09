import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/features/demo/data/demo_storage.dart';
import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/driver/domain/driver_models.dart';
import 'package:unicgp/features/home/domain/home_models.dart';
import 'package:unicgp/features/mall/domain/product.dart';

final demoStoreProvider = ChangeNotifierProvider<DemoStore>(
  (ref) => DemoStore(storage: ref.read(demoStorageProvider)),
);

class DemoStore extends ChangeNotifier {
  DemoStore({DemoStorage? storage}) : _storage = storage {
    restored = _restore();
  }

  final DemoStorage? _storage;
  late final Future<void> restored;
  final Set<String> _dirtyKeys = {};
  Future<void> _storageOperations = Future<void>.value();

  Future<void> get persisted => _storageOperations;
  Map<String, dynamic>? sendDraft;
  Map<String, String> _passwords = {};
  MemberProfile customerProfile = const MemberProfile(
    id: 1,
    nickname: '李晓明',
    avatar: null,
    mobile: '13800138000',
  );

  final DriverProfile driverProfile = const DriverProfile(
    driverId: 2,
    name: '王建国',
    mobile: '13900139000',
    vehicleId: 8,
    plateNo: '渝A12345',
    cargoCapacity: 40,
    cargoCapacityKg: 800,
  );

  final List<Notice> notices = [
    const Notice(
        id: 1,
        title: '国庆中秋双节期间班次调整',
        content: '双节期间 347 路区间、320 路班次加密至每 20 分钟一班，南山方向末班车延长至 22:30。'),
    const Notice(
        id: 2, title: '农产品进城绿色通道上线', content: '生鲜果蔬类寄件可享优先审核、优先配载和全程冷链提示。'),
    const Notice(
        id: 3,
        title: '重邮明志苑驿站正式启用',
        content: '驿站支持校园内寄取件、土特产代销，营业时间 8:00–20:00。'),
  ];

  List<Product> products = [
    const Product(
        id: 1,
        name: '高山脆李',
        fromVillage: '云山村',
        price: 68,
        unit: '斤',
        image: 'assets/products/plum.jpg',
        badge: '产地直发',
        description: '高山生态种植，皮薄肉厚，清甜多汁。',
        stock: 198),
    const Product(
        id: 2,
        name: '土鸡蛋30枚装',
        fromVillage: '大湾村',
        price: 45,
        unit: '箱',
        image: 'assets/products/eggs.jpg',
        badge: '农家散养',
        description: '农家散养土鸡蛋，30枚装。',
        stock: 149),
    const Product(
        id: 3,
        name: '有机红薯粉',
        fromVillage: '竹林乡',
        price: 18,
        unit: '袋',
        image: 'assets/products/vermicelli.jpg',
        description: '传统手工制作，爽滑劲道。',
        stock: 86),
    const Product(
        id: 4,
        name: '野生山核桃',
        fromVillage: '青山镇',
        price: 42,
        unit: '袋',
        image: 'assets/products/walnuts.jpg',
        badge: '深山山货',
        description: '深山野生，自然晾晒。',
        stock: 63),
    const Product(
        id: 5,
        name: '缙云高山茶',
        fromVillage: '缙云村',
        price: 88,
        unit: '盒',
        image: 'assets/products/tea.jpg',
        badge: '明前新茶',
        description: '清香回甘，独立礼盒包装。',
        stock: 35),
    const Product(
        id: 6,
        name: '重庆火锅底料',
        fromVillage: '重庆中心城区',
        price: 29.9,
        unit: '袋',
        image: 'assets/products/hotpot-base.jpg',
        description: '牛油香气浓郁，一袋适合3–5人。',
        stock: 120),
    const Product(
        id: 7,
        name: '重庆小面',
        fromVillage: '重庆中心城区',
        price: 12.8,
        unit: '袋',
        image: 'assets/products/xiaomian.jpg',
        description: '地道麻辣风味，在家轻松煮。',
        stock: 210),
    const Product(
        id: 8,
        name: '涪陵榨菜',
        fromVillage: '涪陵区',
        price: 9.9,
        unit: '包',
        image: 'assets/products/zhacai.jpg',
        description: '鲜脆爽口，佐餐下饭。',
        stock: 168),
    const Product(
        id: 9,
        name: '合川桃片',
        fromVillage: '合川区',
        price: 16.8,
        unit: '盒',
        image: 'assets/products/taopian.jpg',
        description: '软糯香甜，传统糕点。',
        stock: 74),
    const Product(
        id: 10,
        name: '江津米花糖',
        fromVillage: '江津区',
        price: 15.8,
        unit: '袋',
        image: 'assets/products/mihuatang.jpg',
        description: '酥脆化渣，独立小包。',
        stock: 95),
    const Product(
        id: 11,
        name: '城口腊肉',
        fromVillage: '城口县',
        price: 58,
        unit: '斤',
        image: 'assets/products/larou.jpg',
        badge: '高山腊味',
        description: '传统烟熏工艺，真空包装。',
        stock: 42),
    const Product(
        id: 12,
        name: '时令蔬菜礼包',
        fromVillage: '云山村',
        price: 39.9,
        unit: '份',
        image: 'assets/products/vegetables.jpg',
        badge: '今日现摘',
        description: '五种当季蔬菜组合，约4公斤。',
        stock: 28),
    const Product(
      id: 13,
      name: '江津现采莲蓬',
      fromVillage: '江津区',
      price: 19.9,
      unit: '份',
      image: 'assets/products/lotus-green.jpg',
      badge: '清晨现采',
      description: '新鲜莲蓬，接单后现采，每份约500克。',
      stock: 36,
      farmerName: '李师傅家庭农场',
      harvestInfo: '接单后当日清晨采摘',
      routeId: 'JJ-NP',
      traceBatch: 'JJ-LP-001',
    ),
    const Product(
      id: 14,
      name: '江津嫩莲蓬',
      fromVillage: '江津区',
      price: 29.9,
      unit: '盒',
      image: 'assets/products/lotus-pond.jpg',
      badge: '当日现采',
      description: '荷塘鲜采嫩莲蓬，盒装发货。',
      stock: 24,
      farmerName: '陈姐生态农场',
      harvestInfo: '接单后当日清晨采摘',
      routeId: 'JJ-NP',
      traceBatch: 'JJ-LP-002',
    ),
    const Product(
      id: 15,
      name: '江津鲜莲蓬家庭装',
      fromVillage: '江津区',
      price: 39.9,
      unit: '袋',
      image: 'assets/products/lotus-green.jpg',
      badge: '产地直发',
      description: '家庭分享装鲜莲蓬，约1千克。',
      stock: 18,
      farmerName: '周师傅荷塘',
      harvestInfo: '接单后当日清晨采摘',
      routeId: 'JJ-NP',
      traceBatch: 'JJ-LP-003',
    ),
  ];

  final List<DeliveryRoute> deliveryRoutes = [
    const DeliveryRoute(
      id: 'JJ-NP',
      origin: '江津区',
      destination: '南坪自提点',
      cutoffTime: '11:00',
      arrivalTime: '16:00',
      fee: 3,
    ),
  ];

  DeliveryRoute? routeFor(Product product) {
    for (final route in deliveryRoutes) {
      if (route.id == product.routeId) return route;
    }
    return null;
  }

  final Set<int> favoriteProductIds = {2, 5};
  final List<String> recentSearches = [];
  String tastePreference = '时令新鲜';
  String pickupLocation = '南坪自提点';
  bool seasonalAlertsEnabled = false;
  List<int> pendingBundleProductIds = [];
  Map<int, int> pendingBundleQuantities = {};

  List<Product> get seasonalProducts {
    final pattern = switch (tastePreference) {
      '清淡饮食' => RegExp('蔬菜|鸡蛋|茶|桃片'),
      '香辣口味' => RegExp('火锅|小面|榨菜|腊肉'),
      _ => RegExp('脆李|蔬菜|鸡蛋|桃片'),
    };
    final ranked =
        products.where((item) => pattern.hasMatch(item.name)).toList();
    for (final item in products) {
      if (!ranked.contains(item) && item.badge?.isNotEmpty == true) {
        ranked.add(item);
      }
    }
    if (tastePreference == '时令新鲜') {
      ranked.sort((a, b) {
        final aLotus = a.name.contains('莲蓬');
        final bLotus = b.name.contains('莲蓬');
        if (aLotus == bLotus) return 0;
        return aLotus ? -1 : 1;
      });
    }
    return ranked.take(4).toList();
  }

  final List<CargoOrder> cargoOrders = [
    CargoOrder(
      orderNo: 'HY20261203001',
      cargoName: '高山脆李',
      receiver: '陈雨',
      receiverMobile: '13612345678',
      pickupStation: '云山村服务站',
      deliveryStation: '重庆中心城区站',
      weightKg: 12.5,
      itemCount: 3,
      fee: 26,
      status: 2,
      statusName: '运输中',
      vehiclePlate: '渝A12345',
      driverName: '王建国',
      eta: '今天 15:40 前',
      timeline: [
        const TrackingEvent('13:26', '车辆已发车', '王师傅驾驶渝A12345前往重庆中心城区站'),
        const TrackingEvent('12:48', '装车完成', '3件货物已完成装车核验'),
        const TrackingEvent('11:20', '班次已分配', '347路班次，预计15:40前送达'),
        const TrackingEvent('10:05', '订单已创建', '货物审核通过'),
      ],
      legs: [
        const TransportLeg('云山村服务站', '南山换乘站', '渝A12345 · 王建国', '运输中'),
        const TransportLeg('南山换乘站', '重庆中心城区站', '渝B23891 · 赵师傅', '待接续'),
      ],
    ),
    CargoOrder(
      orderNo: 'HY20261202018',
      cargoName: '手工红薯粉',
      receiver: '刘芳',
      receiverMobile: '13587654321',
      pickupStation: '竹林乡服务站',
      deliveryStation: '南山换乘站',
      weightKg: 8,
      itemCount: 2,
      fee: 16,
      status: 1,
      statusName: '待发车',
      vehiclePlate: '渝B23891',
      driverName: '赵师傅',
      eta: '明天 10:30 前',
      timeline: [
        const TrackingEvent('昨天 17:30', '班次已分配', '320路班次，等待发车'),
        const TrackingEvent('昨天 15:12', '订单已创建', '货物审核通过'),
      ],
      legs: [const TransportLeg('竹林乡服务站', '南山换乘站', '渝B23891 · 赵师傅', '待发车')],
    ),
    CargoOrder(
      orderNo: 'HY20261201009',
      cargoName: '山核桃',
      receiver: '周宁',
      receiverMobile: '13411112222',
      pickupStation: '青山镇服务站',
      deliveryStation: '重庆中心城区站',
      weightKg: 5,
      itemCount: 1,
      fee: 10,
      status: 4,
      statusName: '已完成',
      vehiclePlate: '渝A12345',
      driverName: '王建国',
      eta: '12月1日 16:20 已送达',
      timeline: [
        const TrackingEvent('12月1日 16:20', '已签收', '收件人凭取件码完成签收'),
        const TrackingEvent('12月1日 13:05', '车辆已发车', '货物运输中'),
        const TrackingEvent('12月1日 09:40', '订单已创建', '货物审核通过'),
      ],
      legs: [const TransportLeg('青山镇服务站', '重庆中心城区站', '渝A12345 · 王建国', '已完成')],
    ),
  ];

  final List<ProductOrder> productOrders = [
    ProductOrder(
      orderNo: 'SC20261202006',
      productId: 2,
      productName: '土鸡蛋30枚装',
      image: 'assets/products/eggs.jpg',
      quantity: 2,
      amount: 90,
      address: '重庆市南岸区南山街道 18 号',
      status: 1,
      statusName: '配送中',
      timeline: [
        const TrackingEvent('今天 12:48', '司机已装车', '渝A12345，预计今天17:30前送达'),
        const TrackingEvent('昨天 18:10', '订单已确认', '商家已完成备货'),
      ],
    ),
    ProductOrder(
      orderNo: 'SC20261128012',
      productId: 5,
      productName: '缙云高山茶',
      image: 'assets/products/tea.jpg',
      quantity: 1,
      amount: 88,
      address: '重庆市南岸区南山街道 18 号',
      status: 2,
      statusName: '已完成',
      timeline: [
        const TrackingEvent('11月29日 14:20', '已签收', '商品已完成交付'),
        const TrackingEvent('11月28日 16:40', '订单已确认', '商家已发货'),
      ],
    ),
  ];

  final List<BusLine> busLines = [
    const BusLine(
      '347路',
      '云山村服务站',
      '重庆中心城区站',
      ['云山村服务站', '竹林乡服务站', '南山换乘站', '重邮明志苑驿站', '重庆中心城区站'],
      [
        BusVehicle('渝A12345', '南山换乘站', 6, '运行中'),
        BusVehicle('渝A56820', '云山村服务站', 18, '运行中'),
      ],
    ),
    const BusLine(
      '320路',
      '青山镇服务站',
      '南山换乘站',
      ['青山镇服务站', '大湾村服务站', '缙云村服务站', '南山换乘站'],
      [BusVehicle('渝B23891', '缙云村服务站', 9, '运行中')],
    ),
    const BusLine(
      '江津客货邮线',
      '江津区服务站',
      '南坪自提点',
      ['江津区服务站', '几江街道', '南坪自提点'],
      [BusVehicle('渝C32018', '南坪自提点', 26, '运行中')],
    ),
  ];

  List<DriverShift> shifts = [
    const DriverShift(
      shiftId: 1,
      shiftCode: '347-01',
      routeName: '云山村—重庆中心城区',
      plannedDepartureTime: '14:30:00',
      plannedDurationMinutes: 95,
      status: 0,
      statusName: '待发车',
      loadedCount: 6,
      stops: [
        DriverStop(
            stationId: 1,
            stationName: '云山村服务站',
            sequenceNo: 1,
            plannedMinutes: 0),
        DriverStop(
            stationId: 2,
            stationName: '竹林乡服务站',
            sequenceNo: 2,
            plannedMinutes: 25),
        DriverStop(
            stationId: 3,
            stationName: '南山换乘站',
            sequenceNo: 3,
            plannedMinutes: 55),
        DriverStop(
            stationId: 4,
            stationName: '重庆中心城区站',
            sequenceNo: 4,
            plannedMinutes: 95),
      ],
    ),
    const DriverShift(
      shiftId: 2,
      shiftCode: '347-02',
      routeName: '重庆中心城区—云山村',
      plannedDepartureTime: '17:30:00',
      plannedDurationMinutes: 90,
      status: 0,
      statusName: '待发车',
      loadedCount: 3,
      stops: [
        DriverStop(
            stationId: 4,
            stationName: '重庆中心城区站',
            sequenceNo: 1,
            plannedMinutes: 0),
        DriverStop(
            stationId: 3,
            stationName: '南山换乘站',
            sequenceNo: 2,
            plannedMinutes: 40),
        DriverStop(
            stationId: 1,
            stationName: '云山村服务站',
            sequenceNo: 3,
            plannedMinutes: 90),
      ],
    ),
  ];

  final List<AddressEntry> addresses = [
    AddressEntry(1, '李晓明', '13800138000', '重庆市南岸区', '南山街道 18 号', true),
    AddressEntry(2, '李晓梅', '13612345678', '重庆市巴南区', '李家沱街道 26 号', false),
  ];

  final List<NoticeEntry> notifications = [
    NoticeEntry(1, '车辆即将到站', 'HY20261203001 的承运车辆预计6分钟后到达南山换乘站。', '5分钟前',
        'HY20261203001', false),
    NoticeEntry(
        2, '商品已装车', '土鸡蛋30枚装已装上渝A12345。', '今天 12:48', 'SC20261202006', false),
    NoticeEntry(
        3, '寄件已签收', 'HY20261201009 已由收件人签收。', '12月1日', 'HY20261201009', true),
  ];

  final List<AfterSalesRequest> afterSales = [];

  AfterSalesRequest? afterSalesFor(String orderNo) {
    for (final request in afterSales) {
      if (request.orderNo == orderNo) return request;
    }
    return null;
  }

  AfterSalesRequest submitAfterSales({
    required String orderNo,
    required String reason,
    required String description,
    String? imagePath,
  }) {
    final existing = afterSalesFor(orderNo);
    if (existing != null) return existing;
    if (description.trim().isEmpty) throw StateError('请填写问题描述');
    final order = productOrders.firstWhere((item) => item.orderNo == orderNo);
    final request = AfterSalesRequest(
      id: afterSales.length + 1,
      orderNo: orderNo,
      reason: reason,
      description: description.trim(),
      imagePath: imagePath,
      status: '处理中',
    );
    afterSales.insert(0, request);
    order.afterSalesStatus = '处理中';
    notifications.insert(
      0,
      NoticeEntry(
        notifications.length + 1,
        '售后申请已提交',
        '$reason · 等待平台核实',
        '刚刚',
        orderNo,
        false,
      ),
    );
    notifyListeners();
    return request;
  }

  final List<FeedbackEntry> feedback = [
    FeedbackEntry('希望增加到站前提醒。', '11月28日', '已上线车辆到站提醒，可在消息中心查看。'),
  ];

  final List<DriverHandover> handovers = [
    DriverHandover(
        1, 'HY20261203001', '高山脆李 · 3件', '南山换乘站', '渝B23891 · 赵师傅', '待交接'),
    DriverHandover(
        2, 'HY20261202018', '手工红薯粉 · 2件', '南山换乘站', '渝A56820 · 刘师傅', '待接货'),
  ];

  int get unreadCount => notifications.where((item) => !item.isRead).length;

  void savePreferences({
    String? taste,
    String? pickup,
    bool? seasonalAlerts,
  }) {
    tastePreference = taste ?? tastePreference;
    pickupLocation = pickup ?? pickupLocation;
    final enabled = seasonalAlerts == true && !seasonalAlertsEnabled;
    seasonalAlertsEnabled = seasonalAlerts ?? seasonalAlertsEnabled;
    if (enabled) {
      notifications.insert(
        0,
        NoticeEntry(
          notifications.length + 1,
          '时令蔬菜礼包正在预订',
          '$pickupLocation可自提，已按“$tastePreference”为你保留推荐。可在消息中心查看到站进展。',
          '刚刚',
          null,
          false,
        ),
      );
    }
    notifyListeners();
    unawaited(_write(
        'preferences',
        jsonEncode({
          'taste': tastePreference,
          'pickup': pickupLocation,
          'alerts': seasonalAlertsEnabled,
        })));
  }

  void prepareBundle(List<Product> selection) {
    pendingBundleProductIds = [for (final item in selection) item.id];
    pendingBundleQuantities = {for (final item in selection) item.id: 1};
  }

  int pendingBundleQuantity(Product product) {
    return pendingBundleQuantities[product.id] ?? 1;
  }

  void updateBundleQuantity(int productId, int quantity) {
    final product = products.firstWhere((item) => item.id == productId);
    if (!pendingBundleProductIds.contains(productId) ||
        quantity < 1 ||
        quantity > (product.stock ?? 0)) {
      return;
    }
    pendingBundleQuantities = Map<int, int>.from(pendingBundleQuantities)
      ..[productId] = quantity;
    notifyListeners();
  }

  void removeBundleProduct(int productId) {
    pendingBundleProductIds =
        pendingBundleProductIds.where((id) => id != productId).toList();
    pendingBundleQuantities = Map<int, int>.from(pendingBundleQuantities)
      ..remove(productId);
    notifyListeners();
  }

  List<Product> get pendingBundleProducts => products
      .where((item) => pendingBundleProductIds.contains(item.id))
      .toList();

  ProductOrder placeProductBundle(List<Product> items, String address) {
    int quantityFor(Product item) => pendingBundleQuantity(item);
    if (items.length < 2 ||
        items.any(
            (item) => item.stock == null || item.stock! < quantityFor(item))) {
      throw StateError('组合商品库存不足');
    }
    for (final item in items) {
      _changeStock(item.id, -quantityFor(item));
    }
    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + (item.price?.toDouble() ?? 0) * quantityFor(item),
    );
    final totalQuantity = items.fold<int>(
      0,
      (sum, item) => sum + quantityFor(item),
    );
    final fee = routeFor(items.first)?.fee ?? 3;
    final order = ProductOrder(
      orderNo:
          'ZH20261209${(productOrders.length + 20).toString().padLeft(3, '0')}',
      productId: items.first.id,
      productName: '周末家庭聚餐组合',
      image: items.first.image,
      quantity: totalQuantity,
      amount: subtotal + fee,
      address: address,
      status: 0,
      statusName: '待发货',
      timeline: [
        const TrackingEvent('刚刚', '组合订单已创建', '商品将按同线路合并备货与配载'),
      ],
      bundleItems: [
        for (final item in items)
          '${item.name} ×${quantityFor(item)} ${item.unit ?? '件'} · ¥${((item.price ?? 0) * quantityFor(item)).toStringAsFixed(2)}',
      ],
      shippingFee: fee,
      bundleProductIds: [for (final item in items) item.id],
      bundleQuantities: {for (final item in items) item.id: quantityFor(item)},
    );
    productOrders.insert(0, order);
    notifications.insert(
      0,
      NoticeEntry(
        notifications.length + 1,
        '组合订单已创建',
        '$totalQuantity件商品已合并配载，农户将分别备货。',
        '刚刚',
        order.orderNo,
        false,
      ),
    );
    pendingBundleProductIds = [];
    pendingBundleQuantities = {};
    notifyListeners();
    return order;
  }

  void toggleFavorite(int productId) {
    if (!favoriteProductIds.add(productId)) {
      favoriteProductIds.remove(productId);
    }
    notifyListeners();
    unawaited(_write('favorites', jsonEncode(favoriteProductIds.toList())));
  }

  void _changeStock(int productId, int delta) {
    final index = products.indexWhere((item) => item.id == productId);
    if (index < 0) throw StateError('商品不存在');
    final current = products[index];
    final nextStock = (current.stock ?? 0) + delta;
    if (nextStock < 0) throw StateError('商品库存不足');
    products = List<Product>.from(products);
    products[index] = Product(
      id: current.id,
      name: current.name,
      fromVillage: current.fromVillage,
      price: current.price,
      unit: current.unit,
      image: current.image,
      imageUrl: current.imageUrl,
      badge: current.badge,
      description: current.description,
      stock: nextStock,
      farmerName: current.farmerName,
      harvestInfo: current.harvestInfo,
      routeId: current.routeId,
      traceBatch: current.traceBatch,
    );
  }

  ProductOrder placeProductOrder(
      Product product, int quantity, String address) {
    if (quantity < 1) throw StateError('购买数量无效');
    _changeStock(product.id, -quantity);
    final order = ProductOrder(
      orderNo:
          'SC20261203${(productOrders.length + 20).toString().padLeft(3, '0')}',
      productId: product.id,
      productName: product.name,
      image: product.image,
      quantity: quantity,
      amount: ((product.price ?? 0) * quantity).toDouble(),
      address: address,
      status: 0,
      statusName: '待发货',
      timeline: [const TrackingEvent('刚刚', '订单已创建', '商家将尽快备货')],
    );
    productOrders.insert(0, order);
    notifications.insert(
        0,
        NoticeEntry(notifications.length + 1, '订单已创建',
            '${product.name}已提交，商家将尽快备货。', '刚刚', order.orderNo, false));
    notifyListeners();
    return order;
  }

  void cancelProductOrder(String orderNo) {
    final order = productOrders.firstWhere((item) => item.orderNo == orderNo);
    if (order.status != 0) return;
    if (order.bundleQuantities.isNotEmpty) {
      for (final entry in order.bundleQuantities.entries) {
        _changeStock(entry.key, entry.value);
      }
    } else if (order.bundleProductIds.isEmpty) {
      _changeStock(order.productId, order.quantity);
    } else {
      for (final productId in order.bundleProductIds) {
        _changeStock(productId, 1);
      }
    }
    order.status = 3;
    order.statusName = '已取消';
    order.timeline.insert(0, const TrackingEvent('刚刚', '订单已取消', '本次订单不会产生费用'));
    notifyListeners();
  }

  CargoOrder createCargoOrder({
    required String cargoName,
    required String receiver,
    required String mobile,
    required String pickup,
    required String delivery,
    required double weight,
    required int itemCount,
    String cargoType = '普通货物',
    double? volumeM3,
    bool isFresh = false,
    String? photoPath,
  }) {
    final order = CargoOrder(
      orderNo:
          'HY20261203${(cargoOrders.length + 20).toString().padLeft(3, '0')}',
      cargoName: cargoName,
      receiver: receiver,
      receiverMobile: mobile,
      pickupStation: pickup,
      deliveryStation: delivery,
      weightKg: weight,
      itemCount: itemCount,
      fee: 8.0 * itemCount + 4.0,
      status: 0,
      statusName: '待分配',
      vehiclePlate: '待分配',
      driverName: '待分配',
      eta: '班次分配后显示',
      timeline: [const TrackingEvent('刚刚', '寄件已提交', '货物审核通过，等待分配班次')],
      legs: [TransportLeg(pickup, delivery, '待分配车辆', '待分配')],
      cargoType: cargoType,
      volumeM3: volumeM3,
      isFresh: isFresh,
      photoPath: photoPath,
    );
    cargoOrders.insert(0, order);
    notifications.insert(
        0,
        NoticeEntry(notifications.length + 1, '寄件已提交',
            '${order.orderNo}已创建，等待分配班次。', '刚刚', order.orderNo, false));
    notifyListeners();
    return order;
  }

  void advanceCargo(String orderNo, {OrderEvidence? evidence}) {
    final order = cargoOrders.firstWhere((item) => item.orderNo == orderNo);
    if (order.status < 2) {
      order.status = 2;
      order.statusName = '运输中';
      order.loadingEvidence = evidence;
      order.timeline.insert(
        0,
        TrackingEvent(
          '刚刚',
          '运输已开始',
          '司机已确认装车${evidence?.note.isNotEmpty == true ? ' · ${evidence!.note}' : ''}',
        ),
      );
      notifications.insert(
        0,
        NoticeEntry(
          notifications.length + 1,
          '货物已装车',
          '${order.cargoName}已开始运输。',
          '刚刚',
          orderNo,
          false,
        ),
      );
    } else if (order.status == 2) {
      order.status = 4;
      order.statusName = '已完成';
      order.deliveryEvidence = evidence;
      order.timeline.insert(
        0,
        TrackingEvent(
          '刚刚',
          '已妥投',
          '司机已确认交付${evidence?.note.isNotEmpty == true ? ' · ${evidence!.note}' : ''}',
        ),
      );
      notifications.insert(
        0,
        NoticeEntry(
          notifications.length + 1,
          '货物已妥投',
          '${order.cargoName}已完成交付。',
          '刚刚',
          orderNo,
          false,
        ),
      );
    } else {
      return;
    }
    notifyListeners();
  }

  void advanceShift(int shiftId) {
    final index = shifts.indexWhere((item) => item.shiftId == shiftId);
    if (index < 0) return;
    final current = shifts[index];
    final nextStatus = current.status == 0 ? 1 : 2;
    shifts = List<DriverShift>.from(shifts);
    shifts[index] = DriverShift(
      shiftId: current.shiftId,
      shiftCode: current.shiftCode,
      routeName: current.routeName,
      plannedDepartureTime: current.plannedDepartureTime,
      plannedDurationMinutes: current.plannedDurationMinutes,
      status: nextStatus,
      statusName: nextStatus == 1 ? '在途' : '已完成',
      loadedCount: current.loadedCount,
      currentStationId: current.currentStationId,
      stops: current.stops,
    );
    notifyListeners();
  }

  void completeHandover(int id, {OrderEvidence? evidence}) {
    final handover = handovers.firstWhere((item) => item.id == id);
    if (handover.status == '已交接') return;
    handover.status = '已交接';
    handover.evidence = evidence;
    notifications.insert(
      0,
      NoticeEntry(
        notifications.length + 1,
        '交接已完成',
        '${handover.orderNo} · ${handover.station}',
        '刚刚',
        handover.orderNo,
        false,
      ),
    );
    notifyListeners();
  }

  void markNotificationRead(int id) {
    notifications.firstWhere((item) => item.id == id).isRead = true;
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final item in notifications) {
      item.isRead = true;
    }
    notifyListeners();
  }

  void addAddress(String name, String mobile, String region, String detail) {
    addresses.add(AddressEntry(
        addresses.length + 1, name, mobile, region, detail, addresses.isEmpty));
    notifyListeners();
  }

  void setDefaultAddress(int id) {
    for (final item in addresses) {
      item.isDefault = item.id == id;
    }
    notifyListeners();
  }

  void addFeedback(String content) {
    feedback.insert(0, FeedbackEntry(content, '刚刚', null));
    notifyListeners();
  }

  Future<void> _restore() async {
    final storage = _storage;
    if (storage == null) return;
    try {
      final values = await Future.wait<String?>([
        storage.read('profile'),
        storage.read('preferences'),
        storage.read('favorites'),
        storage.read('recent'),
        storage.read('send_draft'),
        storage.read('passwords'),
      ]);
      if (!_dirtyKeys.contains('profile') && values[0] != null) {
        customerProfile = MemberProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(values[0]!) as Map),
        );
      }
      if (!_dirtyKeys.contains('preferences') && values[1] != null) {
        final preferences = Map<String, dynamic>.from(
          jsonDecode(values[1]!) as Map,
        );
        tastePreference = preferences['taste']?.toString() ?? tastePreference;
        pickupLocation = preferences['pickup']?.toString() ?? pickupLocation;
        seasonalAlertsEnabled = preferences['alerts'] == true;
      }
      if (!_dirtyKeys.contains('favorites') && values[2] != null) {
        favoriteProductIds
          ..clear()
          ..addAll(
            (jsonDecode(values[2]!) as List)
                .map((item) => (item as num).toInt()),
          );
      }
      if (!_dirtyKeys.contains('recent') && values[3] != null) {
        recentSearches
          ..clear()
          ..addAll(
              (jsonDecode(values[3]!) as List).map((item) => item.toString()));
      }
      if (!_dirtyKeys.contains('send_draft') && values[4] != null) {
        sendDraft = Map<String, dynamic>.from(jsonDecode(values[4]!) as Map);
      }
      if (!_dirtyKeys.contains('passwords') && values[5] != null) {
        _passwords = Map<String, String>.from(jsonDecode(values[5]!) as Map);
      }
      notifyListeners();
    } on Object {
      return;
    }
  }

  void saveProfile({required String nickname, String? avatar}) {
    customerProfile = MemberProfile(
      id: customerProfile.id,
      nickname: nickname,
      avatar: avatar,
      mobile: customerProfile.mobile,
    );
    notifyListeners();
    unawaited(_write(
        'profile',
        jsonEncode({
          'id': customerProfile.id,
          'nickname': customerProfile.nickname,
          'avatar': customerProfile.avatar,
          'mobile': customerProfile.mobile,
        })));
  }

  String passwordFor(String mobile) => _passwords[mobile] ?? '123456';

  void changePassword(String mobile, String current, String next) {
    if (passwordFor(mobile) != current) {
      throw StateError('当前密码不正确');
    }
    if (next.length < 4 || next.length > 16) {
      throw StateError('密码长度应为 4–16 位');
    }
    _passwords[mobile] = next;
    notifyListeners();
    unawaited(_write('passwords', jsonEncode(_passwords)));
  }

  Future<bool> saveSendDraft(
    Map<String, dynamic> value, {
    bool notify = true,
  }) async {
    sendDraft = value;
    if (notify) notifyListeners();
    return _write('send_draft', jsonEncode(value));
  }

  Future<void> clearSendDraft({bool notify = true}) async {
    sendDraft = null;
    await _delete('send_draft');
    if (notify) notifyListeners();
  }

  Future<bool> clearLocalDemoData() async {
    for (final key in const [
      'profile',
      'preferences',
      'favorites',
      'recent',
      'send_draft',
      'passwords',
    ]) {
      if (!await _delete(key)) return false;
    }
    return true;
  }

  Future<bool> _write(String key, String value) {
    return _persist(key, (storage) => storage.write(key, value));
  }

  Future<bool> _delete(String key) {
    return _persist(key, (storage) => storage.delete(key));
  }

  Future<bool> _persist(
    String key,
    Future<void> Function(DemoStorage storage) operation,
  ) {
    _dirtyKeys.add(key);
    final result = _storageOperations.then((_) async {
      await restored;
      try {
        final storage = _storage;
        if (storage != null) await operation(storage);
        return true;
      } on Object {
        return false;
      }
    });
    _storageOperations = result.then((_) {});
    return result;
  }

  void addRecentSearch(String orderNo) {
    recentSearches.remove(orderNo);
    recentSearches.insert(0, orderNo);
    if (recentSearches.length > 5) recentSearches.removeLast();
    notifyListeners();
    unawaited(_write('recent', jsonEncode(recentSearches)));
  }
}
