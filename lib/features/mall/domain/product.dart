import 'package:unicgp/features/commerce/domain/commerce_models.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    this.fromVillage,
    this.price,
    this.unit,
    this.image,
    this.imageUrl,
    this.badge,
    this.description,
    int? stock,
    this.farmerName,
    this.harvestInfo,
    this.routeId,
    this.traceBatch,
    this.farmerId = 3,
    this.variants = const [],
    this.batches = const [],
    this.pickupHours = 48,
    this.dataMode = 'demo',
  }) : _stock = stock;

  final int id;
  final String name;
  final String? fromVillage;
  final num? price;
  final String? unit;
  final String? image;
  final String? imageUrl;
  final String? badge;
  final String? description;
  final int? _stock;
  final String? farmerName;
  final String? harvestInfo;
  final String? routeId;
  final String? traceBatch;
  final int farmerId;
  final List<ProductVariant> variants;
  final List<HarvestBatch> batches;
  final int pickupHours;
  final String dataMode;

  int? get stock {
    if (variants.isNotEmpty) {
      return variants.fold<int>(0, (sum, variant) => sum + variant.stock);
    }
    return _stock;
  }

  List<ProductVariant> get availableVariants {
    if (variants.isNotEmpty) return variants;
    return [
      ProductVariant(
        id: 'default',
        label: unit == null ? '标准装' : '标准装 / $unit',
        price: (price ?? 0).toDouble(),
        unit: unit ?? '件',
        stock: _stock ?? 0,
        batchId: traceBatch ?? 'default-batch',
      ),
    ];
  }

  ProductVariant? variantById(String id) {
    for (final variant in availableVariants) {
      if (variant.id == id) return variant;
    }
    return null;
  }

  Product copyWith({
    String? name,
    String? fromVillage,
    num? price,
    String? unit,
    String? image,
    String? imageUrl,
    String? badge,
    String? description,
    int? stock,
    String? farmerName,
    String? harvestInfo,
    String? routeId,
    String? traceBatch,
    int? farmerId,
    List<ProductVariant>? variants,
    List<HarvestBatch>? batches,
    int? pickupHours,
    String? dataMode,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        fromVillage: fromVillage ?? this.fromVillage,
        price: price ?? this.price,
        unit: unit ?? this.unit,
        image: image ?? this.image,
        imageUrl: imageUrl ?? this.imageUrl,
        badge: badge ?? this.badge,
        description: description ?? this.description,
        stock: stock ?? _stock,
        farmerName: farmerName ?? this.farmerName,
        harvestInfo: harvestInfo ?? this.harvestInfo,
        routeId: routeId ?? this.routeId,
        traceBatch: traceBatch ?? this.traceBatch,
        farmerId: farmerId ?? this.farmerId,
        variants: variants ?? this.variants,
        batches: batches ?? this.batches,
        pickupHours: pickupHours ?? this.pickupHours,
        dataMode: dataMode ?? this.dataMode,
      );

  factory Product.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name']?.toString();
    if (id is! num || name == null || name.isEmpty) {
      throw const FormatException('商品格式无效');
    }
    return Product(
      id: id.toInt(),
      name: name,
      fromVillage: json['fromVillage']?.toString(),
      price: json['price'] as num?,
      unit: json['unit']?.toString(),
      image: json['image']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      badge: json['badge']?.toString(),
      description: json['description']?.toString(),
      stock: (json['stock'] as num?)?.toInt(),
      farmerName: json['farmerName']?.toString(),
      harvestInfo: json['harvestInfo']?.toString(),
      routeId: json['routeId']?.toString(),
      traceBatch: json['traceBatch']?.toString(),
      farmerId: (json['farmerId'] as num? ?? 3).toInt(),
      variants: [
        for (final variant in (json['variants'] as List? ?? const []))
          ProductVariant.fromJson(Map<String, dynamic>.from(variant as Map)),
      ],
      batches: [
        for (final batch in (json['batches'] as List? ?? const []))
          HarvestBatch.fromJson(Map<String, dynamic>.from(batch as Map)),
      ],
      pickupHours: (json['pickupHours'] as num? ?? 48).toInt(),
      dataMode: json['dataMode']?.toString() ?? 'demo',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fromVillage': fromVillage,
        'price': price,
        'unit': unit,
        'image': image,
        'imageUrl': imageUrl,
        'badge': badge,
        'description': description,
        'stock': _stock,
        'farmerName': farmerName,
        'harvestInfo': harvestInfo,
        'routeId': routeId,
        'traceBatch': traceBatch,
        'farmerId': farmerId,
        'variants': [for (final variant in variants) variant.toJson()],
        'batches': [for (final batch in batches) batch.toJson()],
        'pickupHours': pickupHours,
        'dataMode': dataMode,
      };
}
