import 'package:cloud_firestore/cloud_firestore.dart';

/// Representasi satu item di dalam sebuah transaksi checkout.
class CheckoutItemModel {
  final String name;
  final String category;
  final int price;
  final int quantity;
  final int subtotal;

  CheckoutItemModel({
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory CheckoutItemModel.fromMap(Map<String, dynamic> map) {
    return CheckoutItemModel(
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      price: (map['price'] ?? 0) as int,
      quantity: (map['quantity'] ?? 0) as int,
      subtotal: (map['subtotal'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'price': price,
        'quantity': quantity,
        'subtotal': subtotal,
      };
}

/// Representasi satu transaksi checkout (dokumen di koleksi Firestore
/// 'checkouts').
class CheckoutModel {
  final String id;
  final List<CheckoutItemModel> items;
  final int totalPrice;
  final int totalItems;
  final DateTime timestamp;

  CheckoutModel({
    required this.id,
    required this.items,
    required this.totalPrice,
    required this.totalItems,
    required this.timestamp,
  });

  factory CheckoutModel.fromMap(String id, Map<String, dynamic> map) {
    final rawItems = (map['items'] as List?) ?? [];
    final ts = map['timestamp'];

    return CheckoutModel(
      id: id,
      items: rawItems
          .map((e) => CheckoutItemModel.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      totalPrice: (map['totalPrice'] ?? 0) as int,
      totalItems: (map['totalItems'] ?? 0) as int,
      // Saat baru ditulis dengan FieldValue.serverTimestamp(), untuk sesaat
      // nilainya bisa null di cache lokal sebelum server merespons.
      timestamp: ts is Timestamp ? ts.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'items': items.map((i) => i.toMap()).toList(),
        'totalPrice': totalPrice,
        'totalItems': totalItems,
        'timestamp': FieldValue.serverTimestamp(),
      };
}