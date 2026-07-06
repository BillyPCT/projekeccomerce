import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  final String id;
  final String name;
  final String category;
  final int price;
  final double rating;
  final int reviews;
  final String image;
  final DateTime createdAt;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.image,
    required this.createdAt,
  });

  /// Firestore document → Product
  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Product(
      id: doc.id,
      name: data['name'] as String? ?? '',
      category: data['category'] as String? ?? 'Arabika',
      price: (data['price'] as num?)?.toInt() ?? 0,
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviews: (data['reviews'] as num?)?.toInt() ?? 0,
      image: data['image'] as String? ?? '☕',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Product → Map untuk Firestore
  Map<String, dynamic> toFirestore() => {
        'name': name,
        'category': category,
        'price': price,
        'rating': rating,
        'reviews': reviews,
        'image': image,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}