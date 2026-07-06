// import 'produkmodel.dart';
// import 'produkservice.dart';

// class ProductRepository {
//   /// Cache untuk mengurangi API calls
//   static List<Product>? _cachedProducts;
//   static DateTime? _cacheTimestamp;
//   static const Duration _cacheDuration = Duration(minutes: 5);

//   /// Check cache validity
//   static bool get isCacheValid {
//     return _cachedProducts != null &&
//         _cacheTimestamp != null &&
//         DateTime.now().difference(_cacheTimestamp!) < _cacheDuration;
//   }

//   /// Clear cache
//   static void clearCache() {
//     _cachedProducts = null;
//     _cacheTimestamp = null;
//     print('🧹 Cache cleared');
//   }

//   /// Mengambil semua produk dengan cache
//   static Future<List<Product>> getAllProducts({bool forceRefresh = false}) async {
//     if (!forceRefresh && isCacheValid) {
//       print('✅ Returning cached products');
//       return _cachedProducts ?? [];
//     }

//     print('🔄 Fetching products from Firestore...');
//     final products = await ProductService.getAllProducts();

//     _cachedProducts = products;
//     _cacheTimestamp = DateTime.now();

//     print('✅ Cached ${products.length} products');
//     return products;
//   }

//   /// Get Stream produk (real-time updates) - tanpa cache
//   static Stream<List<Product>> getProductsStream() {
//     return ProductService.getProductsStream();
//   }

//   /// Get Stream produk berdasarkan kategori
//   static Stream<List<Product>> getProductsByCategoryStream(String category) {
//     return ProductService.getProductsByCategoryStream(category);
//   }

//   /// Mengambil produk berdasarkan kategori
//   static Future<List<Product>> getProductsByCategory(String category) async {
//     final allProducts = await getAllProducts();
//     if (category == 'Semua') {
//       return allProducts;
//     }
//     return allProducts.where((p) => p.category == category).toList();
//   }

//   /// Sorting produk
//   static List<Product> sortProducts(List<Product> products, String sortBy) {
//     final sorted = List<Product>.from(products);

//     switch (sortBy) {
//       case 'Harga Terendah':
//         sorted.sort((a, b) => a.price.compareTo(b.price));
//         break;
//       case 'Harga Tertinggi':
//         sorted.sort((a, b) => b.price.compareTo(a.price));
//         break;
//       case 'Rating':
//         sorted.sort((a, b) => b.rating.compareTo(a.rating));
//         break;
//       case 'Stok Tersedia':
//         sorted.sort((a, b) => b.stock.compareTo(a.stock));
//         break;
//       case 'Terbaru':
//       default:
//         sorted.sort((a, b) {
//           final dateA = a.createdAt ?? DateTime.now();
//           final dateB = b.createdAt ?? DateTime.now();
//           return dateB.compareTo(dateA);
//         });
//     }

//     return sorted;
//   }

//   /// Cari produk
//   static Future<List<Product>> searchProducts(String query) async {
//     if (query.isEmpty) {
//       return await getAllProducts();
//     }
//     print('🔍 Searching products: $query');
//     return await ProductService.searchProducts(query);
//   }

//   /// Tambah produk baru
//   static Future<Product?> addProduct(Product product) async {
//     print('➕ Adding product: ${product.name}');
//     final newProduct = await ProductService.createProduct(product);
//     if (newProduct != null) {
//       clearCache();
//       print('✅ Product added successfully');
//     } else {
//       print('❌ Failed to add product');
//     }
//     return newProduct;
//   }

//   /// Update produk
//   static Future<Product?> updateProduct(String id, Product product) async {
//     print('✏️ Updating product: $id');
//     final updated = await ProductService.updateProduct(id, product);
//     if (updated != null) {
//       if (_cachedProducts != null) {
//         final index = _cachedProducts!.indexWhere((p) => p.id == id);
//         if (index != -1) {
//           _cachedProducts![index] = updated;
//           print('✅ Product updated successfully');
//         }
//       }
//     } else {
//       print('❌ Failed to update product');
//     }
//     return updated;
//   }

//   /// Hapus produk
//   static Future<bool> deleteProduct(String id) async {
//     print('🗑️ Deleting product: $id');
//     final success = await ProductService.deleteProduct(id);
//     if (success) {
//       if (_cachedProducts != null) {
//         _cachedProducts!.removeWhere((p) => p.id == id);
//         print('✅ Product deleted successfully');
//       }
//     } else {
//       print('❌ Failed to delete product');
//     }
//     return success;
//   }

//   /// Update stok produk
//   static Future<bool> updateProductStock(String id, int newStock) async {
//     print('📦 Updating stock for product: $id to $newStock');
//     final success = await ProductService.updateProductStock(id, newStock);
//     if (success && _cachedProducts != null) {
//       final index = _cachedProducts!.indexWhere((p) => p.id == id);
//       if (index != -1) {
//         final updated = _cachedProducts![index].copyWith(stock: newStock);
//         _cachedProducts![index] = updated;
//         print('✅ Stock updated successfully');
//       }
//     }
//     return success;
//   }

//   /// Get total produk
//   static Future<int> getTotalProductCount() async {
//     final products = await getAllProducts();
//     return products.length;
//   }

//   /// Get total stok
//   static Future<int> getTotalStock() async {
//     final products = await getAllProducts();
//     return products.fold<int>(0, (sum, product) => sum + product.stock);
//   }

//   /// Get kategori yang tersedia
//   static Future<List<String>> getCategories() async {
//     final products = await getAllProducts();
//     final categories = <String>{'Semua'};
//     for (var product in products) {
//       categories.add(product.category);
//     }
//     return categories.toList()..sort();
//   }

//   /// Get produk dengan stok tertinggi
//   static Future<Product?> getProductWithHighestStock() async {
//     final products = await getAllProducts();
//     if (products.isEmpty) return null;
//     return products.reduce((a, b) => a.stock > b.stock ? a : b);
//   }

//   /// Get produk dengan rating tertinggi
//   static Future<Product?> getProductWithHighestRating() async {
//     final products = await getAllProducts();
//     if (products.isEmpty) return null;
//     return products.reduce((a, b) => a.rating > b.rating ? a : b);
//   }

//   /// Get produk yang sedang diskon/promo
//   static Future<List<Product>> getPromoProducts() async {
//     final products = await getAllProducts();
//     return products.where((p) => p.price < 70000).toList();
//   }

//   /// Initialize dummy data on first run
//   static Future<void> initializeDummyData() async {
//     try {
//       await ProductService.initializeDummyData();
//       clearCache();
//     } catch (e) {
//       print('❌ Error initializing dummy data: $e');
//     }
//   }
// }