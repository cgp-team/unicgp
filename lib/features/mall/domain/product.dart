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
    this.stock,
    this.farmerName,
    this.harvestInfo,
    this.routeId,
    this.traceBatch,
  });

  final int id;
  final String name;
  final String? fromVillage;
  final num? price;
  final String? unit;
  final String? image;
  final String? imageUrl;
  final String? badge;
  final String? description;
  final int? stock;
  final String? farmerName;
  final String? harvestInfo;
  final String? routeId;
  final String? traceBatch;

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
    );
  }
}
