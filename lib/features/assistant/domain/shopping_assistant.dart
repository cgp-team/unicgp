import 'package:unicgp/features/commerce/data/commerce_repository.dart';
import 'package:unicgp/features/commerce/domain/commerce_models.dart';
import 'package:unicgp/features/mall/domain/product.dart';

class GuideOffer {
  const GuideOffer({
    required this.product,
    required this.variant,
    required this.shipment,
    this.quantity = 1,
  });

  final Product product;
  final ProductVariant variant;
  final ShipmentQuote shipment;
  final int quantity;
}

class GuideReply {
  const GuideReply({
    required this.text,
    this.products = const [],
    this.offers = const [],
    this.bundle = false,
    this.traceability = false,
    this.groupQuote,
  });

  final String text;
  final List<Product> products;
  final List<GuideOffer> offers;
  final bool bundle;
  final bool traceability;
  final CommerceQuote? groupQuote;
}

class GuideIntent {
  const GuideIntent({this.date, this.station, this.people, this.budget});

  final DateTime? date;
  final String? station;
  final int? people;
  final double? budget;
}

class ShoppingAssistant {
  const ShoppingAssistant();

  GuideReply answer(
    String query, {
    required List<Product> catalog,
    List<DeliveryRoute> routes = const [],
    Product? product,
    DateTime? now,
    String pickupStation = '南坪自提点',
    CommerceRepository repository = const LocalCommerceRepository(),
  }) {
    final value = query.trim();
    final time = now ?? DateTime.now();
    if (product != null) {
      return _aboutProduct(
        value,
        product,
        routes,
        time,
        pickupStation,
        repository,
      );
    }
    if (value.isEmpty) {
      return const GuideReply(text: '请告诉我想买的商品、数量、自提点和期望到货日期。');
    }
    final intent = _parseIntent(value, time, routes, pickupStation);
    final station = intent.station ?? pickupStation;
    final candidates = _matchProducts(value, catalog)
        .where((item) => (item.stock ?? 0) > 0)
        .toList();
    final offers = <GuideOffer>[];
    final reasons = <String>{};
    for (final item in candidates) {
      final offer = _offerFor(
        item,
        station,
        intent.date,
        time,
        routes,
        repository,
        failures: reasons,
      );
      if (offer == null) {
        reasons.add('${item.name}暂无可达班次');
      } else {
        offers.add(offer);
      }
    }
    if (offers.isEmpty) {
      return GuideReply(
        text: '没有找到同时满足商品、日期和自提点的可买方案。'
            '${reasons.take(2).join('；')}。请调整需求后再试。',
      );
    }
    if (_isBundleRequest(value, intent)) {
      return _bundleReply(value, intent, offers, station, time, repository);
    }
    final farmerCount =
        offers.map((offer) => offer.product.farmerId).toSet().length;
    return GuideReply(
      text: '找到${offers.length}款可买商品，来自$farmerCount户农户。'
          '商品卡中的价格、班次和运费来自当前演示数据，加入购物车后会再次核验。',
      products: [for (final offer in offers) offer.product],
      offers: offers,
    );
  }

  GuideReply _bundleReply(
    String value,
    GuideIntent intent,
    List<GuideOffer> candidates,
    String station,
    DateTime now,
    CommerceRepository repository,
  ) {
    final groups = <String, List<GuideOffer>>{};
    for (final offer in candidates) {
      final key = '${offer.shipment.route.id}@${offer.shipment.serviceDate}';
      groups.putIfAbsent(key, () => []).add(offer);
    }
    final group = groups.values.fold(<GuideOffer>[], (best, current) {
      return current.length > best.length ? current : best;
    })
      ..sort((a, b) => a.variant.price.compareTo(b.variant.price));
    final selected = <GuideOffer>[];
    CommerceQuote? quote;
    for (final offer in group) {
      final quantity = (intent.people ?? 0) >= 6 &&
              RegExp('蔬菜|鸡蛋').hasMatch(offer.product.name)
          ? 2
          : 1;
      final trial = [
        ...selected,
        GuideOffer(
          product: offer.product,
          variant: offer.variant,
          shipment: offer.shipment,
          quantity: quantity,
        )
      ];
      if (quantity > offer.variant.stock) continue;
      try {
        final trialQuote = repository.quote(
          products: [for (final item in trial) item.product],
          cart: [
            for (final item in trial)
              CartEntry(
                productId: item.product.id,
                variantId: item.variant.id,
                quantity: item.quantity,
              ),
          ],
          routes: [offer.shipment.route],
          pickupStation: station,
          now: now,
          desiredDate: DateTime.parse(offer.shipment.serviceDate),
        );
        if (intent.budget != null && trialQuote.total > intent.budget!) {
          continue;
        }
        selected.add(GuideOffer(
          product: offer.product,
          variant: offer.variant,
          shipment: offer.shipment,
          quantity: quantity,
        ));
        quote = trialQuote;
      } on StateError {
        continue;
      }
    }
    if (selected.length < 2 || quote == null) {
      return const GuideReply(
        text: '没有满足同线路、同班次、同自提点和预算的组合。'
            '可以调整人数、预算或改为单品购买。',
      );
    }
    return GuideReply(
      text: '已按${intent.people == null ? '当前需求' : '${intent.people}人'}筛选同班次组合，'
          '共${quote.itemCount}件，含运费合计¥${quote.total.toStringAsFixed(2)}。'
          '库存和费用需在加购后再次核验。',
      products: [for (final offer in selected) offer.product],
      offers: selected,
      bundle: true,
      groupQuote: quote,
    );
  }

  GuideOffer? _offerFor(
    Product product,
    String station,
    DateTime? desiredDate,
    DateTime now,
    List<DeliveryRoute> routes,
    CommerceRepository repository, {
    Set<String>? failures,
  }) {
    final variant =
        product.availableVariants.where((item) => item.stock > 0).firstOrNull;
    if (variant == null) return null;
    try {
      final quote = repository.quote(
        products: [product],
        cart: [
          CartEntry(productId: product.id, variantId: variant.id, quantity: 1)
        ],
        routes: routes,
        pickupStation: station,
        now: now,
        desiredDate: desiredDate,
      );
      return GuideOffer(
        product: product,
        variant: variant,
        shipment: quote.shipments.first,
      );
    } on StateError catch (error) {
      failures?.add('${product.name}：${error.message}');
      return null;
    }
  }

  GuideIntent _parseIntent(
    String value,
    DateTime now,
    List<DeliveryRoute> routes,
    String fallbackStation,
  ) {
    var station = fallbackStation;
    for (final route in routes) {
      if (value.contains(route.destination) ||
          value.contains(route.destination.replaceAll('自提点', ''))) {
        station = route.destination;
        break;
      }
    }
    final explicitStation =
        RegExp(r'(?:送到|发往|至)([^，,。！？!?\s]+)').firstMatch(value);
    if (explicitStation != null) {
      final value = explicitStation.group(1)!;
      station = routes
              .where(
                (route) =>
                    route.destination == value ||
                    route.destination.startsWith(value),
              )
              .firstOrNull
              ?.destination ??
          value;
    }
    DateTime? date;
    if (value.contains('大后天')) {
      date = now.add(const Duration(days: 3));
    } else if (value.contains('后天')) {
      date = now.add(const Duration(days: 2));
    } else if (value.contains('明天')) {
      date = now.add(const Duration(days: 1));
    } else if (value.contains('今天')) {
      date = now;
    } else if (value.contains('周末')) {
      final offset = (DateTime.saturday - now.weekday + 7) % 7;
      date = now.add(Duration(days: offset));
    }
    final peopleMatch = RegExp(r'(\d+)\s*(?:人|个人)').firstMatch(value);
    final budgetMatch = RegExp(
      r'(?:预算|不超过|控制在)\s*(\d+(?:\.\d+)?)\s*元?',
    ).firstMatch(value);
    return GuideIntent(
      date: date,
      station: station,
      people: peopleMatch == null ? null : int.tryParse(peopleMatch.group(1)!),
      budget:
          budgetMatch == null ? null : double.tryParse(budgetMatch.group(1)!),
    );
  }

  bool _isBundleRequest(String value, GuideIntent intent) {
    return _containsAny(value, const ['聚餐', '组单', '搭配', '农家菜']) ||
        intent.people != null ||
        intent.budget != null;
  }

  GuideReply _aboutProduct(
    String value,
    Product product,
    List<DeliveryRoute> routes,
    DateTime now,
    String station,
    CommerceRepository repository,
  ) {
    if (value.contains('溯源')) {
      return const GuideReply(
        text: '已调出这款商品的产地、批次和承运信息。',
        traceability: true,
      );
    }
    if (_containsAny(value, const ['农药', '农残', '无农'])) {
      return const GuideReply(
        text: '不能仅凭“农家种植”承诺无农药。请查看溯源信息中的检测记录；'
            '没有检测报告时，不作无农药承诺。',
        traceability: true,
      );
    }
    if (_containsAny(value, const ['净重', '包装', '重量'])) {
      return const GuideReply(
        text: '请以所选规格标注的内容物净重为准，外包装不计入净重。'
            '需要称重凭证时，可在自提点向工作人员核对。',
      );
    }
    if (_containsAny(value, const ['保存', '保鲜', '存放', '冷藏'])) {
      return GuideReply(
        text: '本站演示取货期限为到站后${product.pickupHours}小时，'
            '实际保存方式和期限以商品批次说明为准。',
      );
    }
    if (_containsAny(value, const ['售后', '坏果', '赔', '退'])) {
      return const GuideReply(
        text: '可通过订单申请退款或售后，是否赔付需要根据责任与凭证审核。'
            '没有明确规则时，不作坏果包赔承诺。',
      );
    }
    if (_containsAny(value, const ['采摘', '现采', '现摘', '新鲜'])) {
      return GuideReply(
        text: product.harvestInfo ?? '采摘和备货时间由农户接单后确认。',
      );
    }
    if (_containsAny(value, const ['配送', '多久', '送达', '运费', '班车'])) {
      final offer = _offerFor(product, station, null, now, routes, repository);
      if (offer == null) {
        return const GuideReply(text: '当前没有可确认的可达班次，暂时不能承诺送达时间或运费。');
      }
      final shipment = offer.shipment;
      return GuideReply(
        text: '${shipment.route.origin}到${shipment.route.destination}，'
            '${_date(shipment.serviceDate)}预计${_time(shipment.arrival)}到站，'
            '${_time(shipment.cutoff)}截单，当前规格运费¥${shipment.fee.toStringAsFixed(2)}。'
            '这是演示班次，提交时会重新核验。',
      );
    }
    final variant = product.availableVariants.first;
    return GuideReply(
      text: '${product.name}来自${product.fromVillage ?? '产地农户'}，'
          '${variant.label}价格¥${variant.price.toStringAsFixed(2)}，'
          '库存${variant.stock}${variant.unit}。可以查看规格、批次和溯源信息。',
    );
  }

  List<Product> _matchProducts(String value, List<Product> catalog) {
    const keywords = [
      '莲蓬',
      '茶',
      '鸡蛋',
      '蔬菜',
      '水果',
      '脆李',
      '核桃',
      '腊肉',
      '火锅',
      '小面',
      '榨菜',
      '桃片',
      '米花糖',
      '红薯粉',
    ];
    final matched = keywords.where(value.contains).toList();
    final origin = catalog
        .map((item) => item.fromVillage)
        .whereType<String>()
        .where((place) =>
            place.length > 1 && value.contains(place.replaceAll('区', '')))
        .firstOrNull;
    if (_containsAny(value, const ['聚餐', '组单', '搭配', '农家菜'])) {
      return catalog
          .where((item) => origin == null || item.fromVillage == origin)
          .toList();
    }
    if (matched.isEmpty && origin == null) {
      if (_containsAny(value, const ['推荐', '时令', '山货'])) {
        return catalog.where((item) => item.badge?.isNotEmpty == true).toList();
      }
      return const [];
    }
    return catalog.where((item) {
      if (origin != null && item.fromVillage != origin) return false;
      if (matched.isEmpty) return true;
      final content =
          '${item.name} ${item.fromVillage ?? ''} ${item.description ?? ''}';
      return matched.any((keyword) {
        if (keyword == '水果') return RegExp('李|桃|橙|柚|莲蓬').hasMatch(item.name);
        return content.contains(keyword);
      });
    }).toList();
  }

  bool _containsAny(String value, List<String> keywords) {
    return keywords.any(value.contains);
  }
}

String _date(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : '${date.month}月${date.day}日';
}

String _time(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
