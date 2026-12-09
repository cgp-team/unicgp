import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';
import 'package:unicgp/features/mall/domain/product.dart';

final productsProvider = FutureProvider<List<Product>>(
  (ref) => ref.watch(demoStoreProvider).products,
);
