part of 'demo_store.dart';

extension DemoStoreCommerce on DemoStore {
  int get cartCount => cart.fold(0, (sum, item) => sum + item.quantity);

  List<int> get pendingBundleProductIds =>
      [for (final item in cart) item.productId];

  Map<int, int> get pendingBundleQuantities => {
        for (final item in cart) item.productId: item.quantity,
      };

  List<Product> get pendingBundleProducts => products
      .where((product) => pendingBundleProductIds.contains(product.id))
      .toList();

  List<String> get pickupStations => List<String>.unmodifiable(
      {for (final route in deliveryRoutes) route.destination});

  CommerceQuote quoteCart({
    List<CartEntry>? items,
    required String pickupStation,
    DateTime? desiredDate,
    DateTime? now,
  }) {
    return commerceRepository.quote(
      products: products,
      cart: items ?? cart,
      routes: deliveryRoutes,
      pickupStation: pickupStation,
      now: now ?? _clock(),
      desiredDate: desiredDate,
    );
  }

  void addToCart(
    Product product, {
    String? variantId,
    int quantity = 1,
  }) {
    final current = products.firstWhere((item) => item.id == product.id);
    final variant = current.variantById(
      variantId ?? current.availableVariants.first.id,
    );
    if (variant == null) throw StateError('所选规格不存在');
    if (quantity < 1 || quantity > variant.stock) {
      throw StateError('${product.name}库存不足');
    }
    final index = cart.indexWhere(
      (item) => item.productId == product.id && item.variantId == variant.id,
    );
    if (index >= 0 && cart[index].quantity + quantity > variant.stock) {
      throw StateError('${product.name}库存不足');
    }
    cart = List<CartEntry>.from(cart);
    if (index >= 0) {
      cart[index] = cart[index].copyWith(
        quantity: cart[index].quantity + quantity,
      );
    } else {
      cart.add(
        CartEntry(
          productId: product.id,
          variantId: variant.id,
          quantity: quantity,
        ),
      );
    }
    _commitCommerce();
  }

  void updateCartVariant(
    int productId,
    String previousVariantId,
    String nextVariantId,
  ) {
    final product = products.firstWhere((item) => item.id == productId);
    if (product.variantById(nextVariantId) == null) return;
    final index = cart.indexWhere(
      (item) =>
          item.productId == productId && item.variantId == previousVariantId,
    );
    if (index < 0) return;
    final quantity = cart[index].quantity;
    cart = List<CartEntry>.from(cart)..removeAt(index);
    try {
      addToCart(product, variantId: nextVariantId, quantity: quantity);
    } on StateError {
      cart.insert(
          index,
          CartEntry(
            productId: productId,
            variantId: previousVariantId,
            quantity: quantity,
          ));
      rethrow;
    }
  }

  void updateCartQuantity(int productId, String variantId, int quantity) {
    final index = cart.indexWhere(
      (item) => item.productId == productId && item.variantId == variantId,
    );
    if (index < 0 || quantity < 0) return;
    if (quantity == 0) {
      removeCartItem(productId, variantId: variantId);
      return;
    }
    final product = products.firstWhere((item) => item.id == productId);
    final variant = product.variantById(variantId);
    if (variant == null || quantity > variant.stock) return;
    cart = List<CartEntry>.from(cart);
    cart[index] = cart[index].copyWith(quantity: quantity);
    _commitCommerce();
  }

  void removeCartItem(int productId, {String? variantId}) {
    cart = cart
        .where(
          (item) =>
              item.productId != productId ||
              (variantId != null && item.variantId != variantId),
        )
        .toList();
    _commitCommerce();
  }

  void clearCart() {
    cart = [];
    _commitCommerce();
  }

  void prepareBundle(List<Product> selection) {
    cart = [
      for (final product in selection)
        CartEntry(
          productId: product.id,
          variantId: product.availableVariants.first.id,
          quantity: 1,
        ),
    ];
    _commitCommerce();
  }

  int pendingBundleQuantity(Product product) {
    for (final item in cart) {
      if (item.productId == product.id) return item.quantity;
    }
    return 1;
  }

  void updateBundleQuantity(int productId, int quantity) {
    final product = products.firstWhere((item) => item.id == productId);
    updateCartQuantity(productId, product.availableVariants.first.id, quantity);
  }

  void removeBundleProduct(int productId) => removeCartItem(productId);

  ProductOrder checkoutCart({
    required String pickupStation,
    DateTime? desiredDate,
  }) {
    return _checkout(
      entries: cart,
      pickupStation: pickupStation,
      displayAddress: pickupStation,
      desiredDate: desiredDate,
      clearCart: true,
    );
  }

  ProductOrder placeProductOrder(
    Product product,
    int quantity,
    String address,
  ) {
    return _checkout(
      entries: [
        CartEntry(
          productId: product.id,
          variantId: product.availableVariants.first.id,
          quantity: quantity,
        ),
      ],
      pickupStation: _legacyStation(address),
      displayAddress: address,
      autoPay: true,
      statusName: '待发货',
    );
  }

  ProductOrder placeProductBundle(List<Product> items, String address) {
    if (items.length < 2) throw StateError('至少选择两款商品');
    return _checkout(
      entries: cart,
      pickupStation: _legacyStation(address),
      displayAddress: address,
      autoPay: true,
      statusName: '待发货',
      clearCart: true,
    );
  }

  ProductOrder _checkout({
    required List<CartEntry> entries,
    required String pickupStation,
    required String displayAddress,
    DateTime? desiredDate,
    bool autoPay = false,
    String? statusName,
    bool clearCart = false,
  }) {
    expireReservations();
    final now = _clock();
    final quote = quoteCart(
      items: entries,
      pickupStation: pickupStation,
      desiredDate: desiredDate,
      now: now,
    );
    for (final item in quote.items) {
      _changeStock(item.productId, -item.quantity, variantId: item.variantId);
    }
    for (final shipment in quote.shipments) {
      shipment.route.reservedCapacity += shipment.itemCount;
    }
    final orderNo = _nextOrderNo(now);
    final suborders = _subordersFor(orderNo, quote.items);
    final order = ProductOrder(
      orderNo: orderNo,
      productId: quote.items.first.productId,
      productName: quote.items.length == 1
          ? quote.items.first.productName
          : '${quote.items.length}款商品',
      image: quote.items.first.image,
      quantity: quote.itemCount,
      amount: quote.total,
      address: displayAddress,
      status: 0,
      statusName: statusName ?? (autoPay ? '待农户确认' : '待支付'),
      timeline: [
        TrackingEvent(
          '刚刚',
          autoPay ? '订单已创建（演示支付）' : '订单已创建，等待支付',
          autoPay
              ? '库存与班次容量已占用，等待农户确认'
              : '库存与班次容量已锁定${reservationWindow.inMinutes}分钟，超时自动释放',
        ),
      ],
      bundleItems: [
        for (final item in quote.items)
          '${item.productName} · ${item.specification} ×${item.quantity} · ¥${item.total.toStringAsFixed(2)}',
      ],
      shippingFee: quote.shippingFee,
      bundleProductIds: [
        for (final item in quote.items) item.productId,
      ],
      bundleQuantities: {
        for (final item in quote.items) item.productId: item.quantity,
      },
      items: quote.items,
      farmerSuborders: suborders,
      paymentStatus: autoPay ? '演示支付' : '待支付',
      routeId: quote.sameShipment ? quote.shipments.first.route.id : null,
      serviceDate:
          quote.sameShipment ? quote.shipments.first.serviceDate : null,
      pickupStation: pickupStation,
      shipments: quote.shipments,
      reservationExpiresAt: autoPay ? null : now.add(reservationWindow),
      capacityReserved: true,
    );
    productOrders.insert(0, order);
    if (clearCart) cart = [];
    _notice(
      autoPay && quote.items.length > 1
          ? '组合订单已创建'
          : autoPay
              ? '订单已创建'
              : '订单已锁定',
      autoPay ? '这是演示支付订单，农户将开始备货。' : '请在15分钟内完成演示支付。',
      orderNo,
    );
    _commitCommerce();
    return order;
  }

  ProductOrder payProductOrder(String orderNo) {
    final order = _order(orderNo);
    if (order.paymentStatus == '演示支付') return order;
    if (order.statusName != '待支付') throw StateError('当前订单不能支付');
    final expires = order.reservationExpiresAt;
    if (expires != null && !_clock().isBefore(expires)) {
      _releaseOrder(order);
      order.status = 3;
      order.statusName = '已取消';
      order.paymentStatus = '未支付';
      order.timeline.insert(
        0,
        const TrackingEvent('刚刚', '锁单已过期', '库存与班次容量已释放'),
      );
      _commitCommerce();
      throw StateError('锁单已过期，请重新下单');
    }
    order.paymentStatus = '演示支付';
    order.statusName = '待农户确认';
    order.reservationExpiresAt = null;
    order.timeline.insert(
      0,
      const TrackingEvent('刚刚', '演示支付已完成', '没有发生真实扣款，等待农户确认'),
    );
    _notice('演示支付已完成', '$orderNo没有发生真实扣款。', orderNo);
    _commitCommerce();
    return order;
  }

  void expireReservations([DateTime? now]) {
    final time = now ?? _clock();
    var changed = false;
    for (final order in productOrders) {
      final expires = order.reservationExpiresAt;
      if (order.statusName != '待支付' ||
          expires == null ||
          time.isBefore(expires)) {
        continue;
      }
      _releaseOrder(order);
      order.status = 3;
      order.statusName = '已取消';
      order.paymentStatus = '未支付';
      order.timeline.insert(
        0,
        const TrackingEvent('刚刚', '锁单已过期', '库存与班次容量已释放'),
      );
      changed = true;
    }
    if (changed) _commitCommerce();
  }

  void cancelProductOrder(String orderNo) {
    final order = _order(orderNo);
    if (order.status != 0) return;
    _releaseOrder(order);
    order.status = 3;
    order.statusName = '已取消';
    order.paymentStatus = order.paymentStatus == '待支付' ? '未支付' : '演示退款';
    order.timeline.insert(
      0,
      const TrackingEvent('刚刚', '订单已取消', '库存与班次占用已释放'),
    );
    _commitCommerce();
  }

  void _releaseOrder(ProductOrder order) {
    if (!order.stockReleased) {
      for (final item in order.items) {
        _changeStock(item.productId, item.quantity, variantId: item.variantId);
      }
      order.stockReleased = true;
    }
    if (order.capacityReserved) {
      final quantities = <String, int>{};
      for (final item in order.items) {
        quantities.update(
          item.routeId,
          (value) => value + item.quantity,
          ifAbsent: () => item.quantity,
        );
      }
      for (final entry in quantities.entries) {
        final route =
            deliveryRoutes.where((item) => item.id == entry.key).firstOrNull;
        if (route != null) {
          route.reservedCapacity = max(0, route.reservedCapacity - entry.value);
        }
      }
      order.capacityReserved = false;
    }
    order.reservationExpiresAt = null;
  }

  void _changeStock(int productId, int delta, {String? variantId}) {
    final index = products.indexWhere((item) => item.id == productId);
    if (index < 0) throw StateError('商品不存在');
    final product = products[index];
    if (product.variants.isNotEmpty) {
      final variants = [
        for (final variant in product.variants)
          if (variant.id == (variantId ?? product.variants.first.id))
            variant.copyWith(stock: variant.stock + delta)
          else
            variant,
      ];
      if (variants.any((variant) => variant.stock < 0)) {
        throw StateError('商品库存不足');
      }
      products = List<Product>.from(products);
      products[index] = product.copyWith(variants: variants);
    } else {
      final nextStock = (product.stock ?? 0) + delta;
      if (nextStock < 0) throw StateError('商品库存不足');
      products = List<Product>.from(products);
      products[index] = product.copyWith(stock: nextStock);
    }
  }

  List<FarmerSubOrder> _subordersFor(
    String orderNo,
    List<PurchaseItem> items,
  ) {
    final grouped = <int, List<PurchaseItem>>{};
    for (final item in items) {
      grouped.putIfAbsent(item.farmerId, () => []).add(item);
    }
    return [
      for (final entry in grouped.entries)
        FarmerSubOrder(
          id: '$orderNo-F${entry.key}',
          farmerId: entry.key,
          farmerName: entry.value.first.farmerName,
          items: entry.value,
        ),
    ];
  }

  void _normalizeOrder(ProductOrder order) {
    if (order.items.isEmpty) {
      final quantities = order.bundleQuantities.isNotEmpty
          ? order.bundleQuantities
          : {order.productId: order.quantity};
      order.items = [
        for (final entry in quantities.entries)
          if (products.any((product) => product.id == entry.key))
            _purchaseItem(
              products.firstWhere((product) => product.id == entry.key),
              entry.value,
            ),
      ];
      if (order.items.isEmpty && order.productId > 0) {
        order.items = [
          PurchaseItem(
            productId: order.productId,
            variantId: 'default',
            productName: order.productName,
            image: order.image,
            specification: '标准装',
            unitPrice: order.amount / max(1, order.quantity),
            unit: '件',
            quantity: order.quantity,
            farmerId: 3,
            farmerName: '演示农户',
            routeId: '',
            batchId: 'default-batch',
            pickupHours: 48,
          ),
        ];
      }
    }
    if (order.farmerSuborders.isEmpty) {
      order.farmerSuborders = [
        for (final suborder in _subordersFor(order.orderNo, order.items))
          suborder
            ..status = order.status >= 2
                ? FarmerSubOrder.completed
                : order.status >= 1
                    ? FarmerSubOrder.ready
                    : FarmerSubOrder.pending,
      ];
    }
  }

  PurchaseItem _purchaseItem(Product product, int quantity) {
    final variant = product.availableVariants.first;
    return PurchaseItem(
      productId: product.id,
      variantId: variant.id,
      productName: product.name,
      image: product.image,
      specification: variant.label,
      unitPrice: variant.price,
      unit: variant.unit,
      quantity: quantity,
      farmerId: product.farmerId,
      farmerName: product.farmerName ?? product.fromVillage ?? '演示农户',
      routeId: product.routeId ?? '',
      batchId: variant.batchId,
      pickupHours: product.pickupHours,
    );
  }

  Product saveFarmerProduct({
    required int farmerId,
    int? productId,
    String? variantId,
    required String name,
    required String origin,
    required String specification,
    required double price,
    required String unit,
    required int stock,
    required String routeId,
    required String batchId,
    required String batchLabel,
    String? farmerName,
    String? description,
  }) {
    if (name.trim().isEmpty || origin.trim().isEmpty) {
      throw StateError('请填写商品名称和产地');
    }
    if (specification.trim().isEmpty || unit.trim().isEmpty) {
      throw StateError('请填写商品规格和单位');
    }
    if (price <= 0 || stock < 0) throw StateError('请输入有效的价格和库存');
    if (batchId.trim().isEmpty || batchLabel.trim().isEmpty) {
      throw StateError('请填写采摘批次');
    }
    final index = products.indexWhere((item) => item.id == productId);
    final current = index < 0 ? null : products[index];
    if (current != null && current.farmerId != farmerId) {
      throw StateError('只能维护本农户的商品');
    }
    final id =
        productId ?? products.fold(0, (value, item) => max(value, item.id)) + 1;
    final variant = ProductVariant(
      id: variantId ?? current?.availableVariants.first.id ?? 'v$id-default',
      label: specification.trim(),
      price: price,
      unit: unit.trim(),
      stock: stock,
      batchId: batchId.trim(),
    );
    final product = Product(
      id: id,
      name: name.trim(),
      fromVillage: origin.trim(),
      price: price,
      unit: unit.trim(),
      image: current?.image,
      badge: current?.badge ?? '农户上架',
      description: description?.trim().isNotEmpty == true
          ? description!.trim()
          : current?.description ?? '农户维护的演示商品。',
      farmerName: farmerName ?? current?.farmerName ?? '演示农户',
      harvestInfo: '采摘时间以农户接单确认为准',
      routeId: routeId,
      traceBatch: batchId.trim(),
      farmerId: farmerId,
      variants: current == null || current.variants.isEmpty
          ? [variant]
          : [
              for (final existing in current.variants)
                if (existing.id == variant.id) variant else existing,
            ],
      batches: [
        for (final batch in current?.batches ?? const <HarvestBatch>[])
          if (batch.id != batchId.trim()) batch,
        HarvestBatch(id: batchId.trim(), label: batchLabel.trim()),
      ],
      pickupHours: current?.pickupHours ?? 48,
    );
    products = List<Product>.from(products);
    if (index < 0) {
      products.add(product);
    } else {
      products[index] = product;
    }
    _commitCommerce();
    return product;
  }

  void updateFarmerStock({
    required int farmerId,
    required int productId,
    required String variantId,
    required int stock,
  }) {
    final product = products.firstWhere((item) => item.id == productId);
    if (product.farmerId != farmerId || stock < 0) {
      throw StateError('只能维护本农户的有效库存');
    }
    products = List<Product>.from(products);
    products[products.indexWhere((item) => item.id == productId)] =
        product.copyWith(
      variants: [
        for (final variant in product.availableVariants)
          if (variant.id == variantId)
            variant.copyWith(stock: stock)
          else
            variant,
      ],
    );
    _commitCommerce();
  }

  bool farmerOrderAction({
    required int farmerId,
    required String orderNo,
    required String suborderId,
    required String action,
  }) {
    final order = _order(orderNo);
    if (order.paymentStatus != '演示支付' || order.statusName == '退款审核中') {
      return false;
    }
    final suborder = order.farmerSuborders
        .where((item) => item.id == suborderId)
        .firstOrNull;
    if (suborder == null || suborder.farmerId != farmerId) return false;
    if (action == 'accept' && suborder.status == FarmerSubOrder.pending) {
      suborder.status = FarmerSubOrder.preparing;
      order.statusName = '备货中';
      order.timeline.insert(
        0,
        TrackingEvent('刚刚', '农户已接单', '${suborder.farmerName}开始备货'),
      );
    } else if (action == 'ready' &&
        suborder.status == FarmerSubOrder.preparing) {
      suborder.status = FarmerSubOrder.ready;
      order.timeline.insert(
        0,
        TrackingEvent('刚刚', '备货完成', '${suborder.farmerName}等待站点交接'),
      );
      if (order.farmerSuborders.every(
        (item) => item.status == FarmerSubOrder.ready,
      )) {
        order.status = 1;
        order.statusName = '待交接';
        _ensureHandover(order);
      }
    } else if (action == 'reject' &&
        (suborder.status == FarmerSubOrder.pending ||
            suborder.status == FarmerSubOrder.preparing)) {
      suborder.status = FarmerSubOrder.rejected;
      final refund = requestRefund(
        orderNo: orderNo,
        reason: '农户缺货',
        description: '${suborder.farmerName}无法确认本次库存',
      );
      if (order.farmerSuborders.length == 1) {
        reviewRefund(refund.id, approve: true, note: '缺货，演示退款');
      }
      return true;
    } else {
      return false;
    }
    _commitCommerce();
    return true;
  }

  void _ensureHandover(ProductOrder order) {
    if (handovers.any((item) => item.orderNo == order.orderNo)) return;
    final nextId = handovers.fold(0, (value, item) => max(value, item.id)) + 1;
    handovers.add(
      DriverHandover(
        nextId,
        order.orderNo,
        '${order.productName} · ${order.quantity}件',
        order.pickupStation ?? order.address,
        '客货邮班次（演示）',
        order.statusName == '待交接' ? '待交接' : '已交接',
        evidence: order.loadingEvidence,
      ),
    );
  }

  bool stationHandover(
    String orderNo, {
    String note = '',
    OrderEvidence? evidence,
  }) {
    final order = _order(orderNo);
    if (order.statusName != '待交接') return false;
    order.loadingEvidence = evidence ?? order.loadingEvidence;
    final description = note.isNotEmpty
        ? note
        : order.loadingEvidence?.note.isNotEmpty == true
            ? '商品已交由班车承运 · ${order.loadingEvidence!.note}'
            : '商品已交由班车承运';
    order.statusName = '运输中';
    order.timeline.insert(
      0,
      TrackingEvent('刚刚', '站点交接完成', description),
    );
    for (final handover in handovers.where((item) => item.orderNo == orderNo)) {
      handover.status = '已交接';
      handover.evidence = order.loadingEvidence ?? handover.evidence;
    }
    _notice('商品已交接', '$orderNo已交由班车承运。', orderNo);
    _commitCommerce();
    return true;
  }

  bool stationArrive(String orderNo, {OrderEvidence? evidence}) {
    final order = _order(orderNo);
    if (order.statusName != '运输中') return false;
    order.deliveryEvidence = evidence ?? order.deliveryEvidence;
    final code = _nextPickupCode();
    final hours = order.items.fold(
      48,
      (value, item) => min(value, item.pickupHours),
    );
    order.pickup = PickupCredential(
      code: code,
      expiresAt: _clock().add(Duration(hours: hours)),
    );
    order.statusName = '待自提';
    order.timeline.insert(
      0,
      TrackingEvent(
        '刚刚',
        '商品已到站',
        order.deliveryEvidence?.note.isNotEmpty == true
            ? '请买家在取货期限内凭核验码自提 · ${order.deliveryEvidence!.note}'
            : '请买家在取货期限内凭核验码自提',
      ),
    );
    _notice(
      '商品已到站，请自提',
      '$orderNo已到${order.pickupStation ?? '自提点'}，请凭核验码在期限内取货。',
      orderNo,
    );
    _commitCommerce();
    return true;
  }

  bool verifyPickup(String code, {String? orderNo}) {
    final order = productOrders.where((item) {
      if (orderNo != null && item.orderNo != orderNo) return false;
      return item.pickup?.code == code.trim();
    }).firstOrNull;
    if (order == null) return false;
    if (order.pickup?.redeemedAt != null) return true;
    if (order.statusName != '待自提' ||
        _clock().isAfter(order.pickup!.expiresAt)) {
      return false;
    }
    order.pickup = order.pickup!.redeem(_clock());
    order.status = 2;
    order.statusName = '已完成';
    for (final suborder in order.farmerSuborders) {
      suborder.status = FarmerSubOrder.completed;
    }
    order.timeline.insert(
      0,
      const TrackingEvent('刚刚', '自提核销完成', '买家已取走商品，本核验码已使用'),
    );
    _notice('自提已完成', '$orderNo已完成核销。', orderNo);
    _commitCommerce();
    return true;
  }

  RefundRequest requestRefund({
    required String orderNo,
    required String reason,
    required String description,
    String? imagePath,
  }) {
    if (description.trim().isEmpty) throw StateError('请填写问题描述');
    final order = _order(orderNo);
    if (order.paymentStatus == '待支付') throw StateError('请先完成演示支付');
    if (order.status == 3 || order.paymentStatus == '演示退款') {
      throw StateError('订单已关闭，不能重复退款');
    }
    if (order.refundId != null) {
      final existing = refundRequests
          .where((item) => item.id == int.tryParse(order.refundId!))
          .firstOrNull;
      if (existing != null && existing.status == '待审核') return existing;
    }
    final id = refundRequests.fold(0, (value, item) => max(value, item.id)) + 1;
    final refund = RefundRequest(
      id: id,
      orderNo: orderNo,
      reason: reason,
      description: description.trim(),
      amount: order.amount,
      previousStatusName: order.statusName,
      imagePath: imagePath,
    );
    refundRequests.insert(0, refund);
    order.refundId = '$id';
    order.statusName = '退款审核中';
    order.afterSalesStatus = '待审核';
    afterSales.insert(
      0,
      AfterSalesRequest(
        id: id,
        orderNo: orderNo,
        reason: reason,
        description: description.trim(),
        imagePath: imagePath,
        amount: order.amount,
        status: '处理中',
      ),
    );
    _notice('退款申请已提交', '$reason · 等待审核，未发生真实资金变动。', orderNo);
    _commitCommerce();
    return refund;
  }

  RefundRequest? refundFor(String orderNo) {
    for (final request in refundRequests) {
      if (request.orderNo == orderNo) return request;
    }
    return null;
  }

  bool reviewRefund(
    int id, {
    required bool approve,
    String note = '',
    int? farmerId,
  }) {
    final refund = refundRequests.where((item) => item.id == id).firstOrNull;
    if (refund == null || refund.status != '待审核') return false;
    final order = _order(refund.orderNo);
    if (farmerId != null &&
        order.items.any((item) => item.farmerId != farmerId)) {
      return false;
    }
    refund.resolutionNote = note;
    final afterSale = afterSales.where((item) => item.id == id).firstOrNull;
    if (approve) {
      _releaseOrder(order);
      refund.status = '已退款';
      order.status = 3;
      order.statusName = '已退款';
      order.paymentStatus = '演示退款';
      order.afterSalesStatus = '已退款';
      order.timeline.insert(
        0,
        const TrackingEvent('刚刚', '退款审核通过（演示）', '库存与班次占用已释放，未发生真实资金变动'),
      );
      _notice('退款审核通过', '${order.orderNo}已完成演示退款，库存已释放。', order.orderNo);
    } else {
      refund.status = '已拒绝';
      order.statusName = refund.previousStatusName;
      order.afterSalesStatus = '已拒绝';
    }
    if (afterSale != null) {
      afterSale.status = refund.status;
      afterSale.resolutionNote = note;
    }
    _commitCommerce();
    return true;
  }

  DeliveryRoute updateDeliveryRoute({
    required String id,
    required String cutoffTime,
    required String arrivalTime,
    required double fee,
    required double extraItemFee,
    required int capacity,
    required List<int> operatingWeekdays,
    required bool cancelled,
  }) {
    final timePattern = RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$');
    if (!timePattern.hasMatch(cutoffTime) ||
        !timePattern.hasMatch(arrivalTime)) {
      throw StateError('班次时间格式无效');
    }
    final index = deliveryRoutes.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('班次不存在');
    final current = deliveryRoutes[index];
    if (fee < 0 || extraItemFee < 0 || capacity < current.reservedCapacity) {
      throw StateError('运费或容量设置无效');
    }
    if (operatingWeekdays.isEmpty) throw StateError('请至少选择一个运行日');
    final route = current.copyWith(
      cutoffTime: cutoffTime,
      arrivalTime: arrivalTime,
      fee: fee,
      extraItemFee: extraItemFee,
      capacity: capacity,
      operatingWeekdays: operatingWeekdays,
      cancelled: cancelled,
    );
    deliveryRoutes[index] = route;
    if (cancelled) {
      for (final order in productOrders.where(
        (item) => item.routeId == id && item.status != 2 && item.status != 3,
      )) {
        order.statusName = '班次取消';
      }
      _notice('班次已停运', '$id已停运，相关订单需要处理退款。', null);
    }
    _commitCommerce();
    return route;
  }

  ProductOrder _order(String orderNo) =>
      productOrders.firstWhere((item) => item.orderNo == orderNo);

  String _nextOrderNo(DateTime now) {
    final date =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    var suffix = productOrders.length + 1;
    while (productOrders.any(
        (item) => item.orderNo.endsWith(suffix.toString().padLeft(4, '0')))) {
      suffix++;
    }
    return 'SC$date${suffix.toString().padLeft(4, '0')}';
  }

  String _nextPickupCode() {
    final random = Random.secure();
    String code;
    do {
      code = 'XY${100000 + random.nextInt(900000)}';
    } while (productOrders.any((item) => item.pickup?.code == code));
    return code;
  }

  String _legacyStation(String address) {
    for (final route in deliveryRoutes) {
      if (route.destination == address) return address;
    }
    if (pickupStations.contains(pickupLocation)) return pickupLocation;
    return deliveryRoutes.first.destination;
  }

  void _notice(String title, String body, String? orderNo) {
    final id = notifications.fold(0, (value, item) => max(value, item.id)) + 1;
    notifications.insert(
      0,
      NoticeEntry(id, title, body, '刚刚', orderNo, false),
    );
  }

  Map<String, dynamic> _commerceSnapshot() => {
        'version': 1,
        'products': [for (final product in products) product.toJson()],
        'routes': [for (final route in deliveryRoutes) route.toJson()],
        'cart': [for (final item in cart) item.toJson()],
        'orders': [for (final order in productOrders) order.toJson()],
        'handovers': [for (final handover in handovers) handover.toJson()],
        'refunds': [for (final refund in refundRequests) refund.toJson()],
        'afterSales': [for (final request in afterSales) request.toJson()],
        'notifications': [for (final notice in notifications) notice.toJson()],
      };

  void _restoreCommerce(String value) {
    final snapshot = Map<String, dynamic>.from(jsonDecode(value) as Map);
    if (snapshot['version'] != 1) return;
    products = [
      for (final item in (snapshot['products'] as List? ?? const []))
        Product.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    deliveryRoutes
      ..clear()
      ..addAll([
        for (final item in (snapshot['routes'] as List? ?? const []))
          DeliveryRoute.fromJson(Map<String, dynamic>.from(item as Map)),
      ]);
    cart = [
      for (final item in (snapshot['cart'] as List? ?? const []))
        CartEntry.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    productOrders = [
      for (final item in (snapshot['orders'] as List? ?? const []))
        ProductOrder.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    for (final order in productOrders) {
      _normalizeOrder(order);
    }
    if (snapshot['handovers'] is List) {
      handovers
        ..clear()
        ..addAll([
          for (final item in snapshot['handovers'] as List)
            DriverHandover.fromJson(Map<String, dynamic>.from(item as Map)),
        ]);
    }
    for (final order in productOrders.where(
      (item) => item.statusName == '待交接' || item.statusName == '运输中',
    )) {
      _ensureHandover(order);
    }
    refundRequests
      ..clear()
      ..addAll([
        for (final item in (snapshot['refunds'] as List? ?? const []))
          RefundRequest.fromJson(Map<String, dynamic>.from(item as Map)),
      ]);
    afterSales
      ..clear()
      ..addAll([
        for (final item in (snapshot['afterSales'] as List? ?? const []))
          AfterSalesRequest.fromJson(Map<String, dynamic>.from(item as Map)),
      ]);
    notifications
      ..clear()
      ..addAll([
        for (final item in (snapshot['notifications'] as List? ?? const []))
          NoticeEntry.fromJson(Map<String, dynamic>.from(item as Map)),
      ]);
    expireReservations();
  }
}
