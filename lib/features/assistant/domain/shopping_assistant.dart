import 'package:unicgp/features/demo/domain/demo_models.dart';
import 'package:unicgp/features/mall/domain/product.dart';

class GuideReply {
  const GuideReply({
    required this.text,
    this.products = const [],
    this.bundle = false,
    this.traceability = false,
  });

  final String text;
  final List<Product> products;
  final bool bundle;
  final bool traceability;
}

class ShoppingAssistant {
  const ShoppingAssistant();

  GuideReply answer(
    String query, {
    required List<Product> catalog,
    List<DeliveryRoute> routes = const [],
    Product? product,
    DateTime? now,
  }) {
    final value = query.trim();
    if (product != null) return _aboutProduct(value, product);
    if (value.contains('莲蓬') ||
        (value.contains('江津') && value.contains('南坪'))) {
      final date = (now ?? DateTime.now()).add(const Duration(days: 2));
      final items = catalog
          .where((item) => item.name.contains('莲蓬') && (item.stock ?? 0) > 0)
          .toList();
      final farmerCount = items
          .map((item) => item.farmerName ?? item.fromVillage ?? item.name)
          .toSet()
          .length;
      DeliveryRoute? route;
      for (final candidate in routes) {
        if (items.any((item) => item.routeId == candidate.id)) {
          route = candidate;
          break;
        }
      }
      if (items.isEmpty || route == null) {
        return GuideReply(
          text: '已找到$farmerCount户农户的新鲜莲蓬，但当前没有可确认的对应班次。'
              '请先选择取货点。',
          products: items,
        );
      }
      return GuideReply(
        text: '找到$farmerCount户农户的新鲜莲蓬，均为接单后当日清晨现采。可搭乘'
            '${date.month}月${date.day}日${route.origin}→${route.destination}客货邮班车，'
            '预计${route.arrivalTime}到达自提点；运费${route.fee.toStringAsFixed(0)}元，'
            '支持坏果包赔。',
        products: items,
      );
    }
    if (_containsAny(value, const ['聚餐', '农家菜', '组单', '搭配'])) {
      const ids = [12, 2, 11, 6];
      final items = catalog
          .where((item) => ids.contains(item.id) && (item.stock ?? 0) > 0)
          .toList();
      final total = items.fold<double>(
        0,
        (sum, item) => sum + (item.price?.toDouble() ?? 0),
      );
      return GuideReply(
        text: '按3–5人的周末家庭聚餐搭配了时令蔬菜、土鸡蛋、腊味和火锅底料。'
            '这些商品可合并配载，组合价¥${total.toStringAsFixed(2)}，'
            '下单前可逐项确认。',
        products: items,
        bundle: items.length > 1,
      );
    }
    final items = _matchProducts(value, catalog);
    if (items.isNotEmpty) {
      return GuideReply(
        text: '为你找到${items.length}款相关山货，都可使用客货邮班车载运。'
            '点商品可查看产地、库存和配送说明。',
        products: items,
      );
    }
    final recommendations = catalog
        .where((item) => item.badge?.isNotEmpty == true)
        .take(3)
        .toList();
    return GuideReply(
      text: '可以告诉我品类、口味、目的地和期望到货时间。先为你推荐几款当季山货。',
      products: recommendations,
    );
  }

  GuideReply _aboutProduct(String value, Product product) {
    if (value.contains('溯源')) {
      return GuideReply(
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
        text: '商品按页面标注的内容物净重交付，外包装不计入净重。'
            '如需称重凭证，可在收货时向自提点工作人员核对。',
      );
    }
    if (_containsAny(value, const ['保存', '保鲜', '存放', '冷藏'])) {
      return const GuideReply(
        text: '生鲜商品建议到货后尽快取货并冷藏。叶菜类建议24小时内取货；'
            '具体存放时间以商品包装标签为准。',
      );
    }
    if (_containsAny(value, const ['售后', '坏果', '赔', '退'])) {
      return const GuideReply(
        text: '支持坏果包赔。收货时请检查外观和数量，发现问题后保留商品与包装，'
            '通过订单申请售后并提交照片。',
      );
    }
    if (_containsAny(value, const ['采摘', '现采', '现摘', '新鲜'])) {
      return GuideReply(
        text: product.harvestInfo ??
            (product.badge?.contains('现摘') == true
                ? '这款商品由产地农户在接单后当日清晨采摘，再交由对应线路班车承运。'
                : '这款商品由产地农户备货。页面有“现摘”标识时，才会安排接单后采摘。'),
      );
    }
    if (_containsAny(value, const ['配送', '多久', '送达', '运费', '班车'])) {
      return GuideReply(
        text: '商品从${product.fromVillage ?? '产地'}发出，由对应客货邮线路承运。'
            '结算页会在提交前提示截单时间、预计班次和合并配载信息。',
      );
    }
    return GuideReply(
      text: '${product.name}来自${product.fromVillage ?? '产地农户'}，'
          '价格¥${product.price?.toStringAsFixed(2) ?? '--'}，'
          '当前库存${product.stock ?? '--'}件。也可以问我采摘、保存、净重、售后或溯源。',
    );
  }

  List<Product> _matchProducts(String value, List<Product> catalog) {
    const keywords = [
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
    if (matched.isEmpty) return const [];
    return catalog
        .where((item) {
          final content = '${item.name} ${item.fromVillage ?? ''} '
              '${item.description ?? ''}';
          return matched.any((keyword) {
            if (keyword == '水果') {
              return RegExp('李|桃|橙|柚|莲蓬').hasMatch(item.name);
            }
            return content.contains(keyword);
          });
        })
        .take(4)
        .toList();
  }

  bool _containsAny(String value, List<String> keywords) {
    return keywords.any(value.contains);
  }
}
