import 'package:cloud_firestore/cloud_firestore.dart';

import 'produkmodel.dart';

class ProductService {
  final _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('products');

  // ─────────────────────────────────────────────────────────
  // AUTO-SEED  – dipanggil sekali di main() saat app pertama jalan
  // Jika koleksi 'products' kosong, 8 produk awal akan dibuat otomatis.
  // ─────────────────────────────────────────────────────────

  static const List<Map<String, dynamic>> _initialProducts = [
    {
      'name': 'Arabika Sumatera',
      'category': 'Arabika',
      'price': 85000,
      'rating': 4.8,
      'reviews': 245,
      'image': '☕',
    },
    {
      'name': 'Robusta Lampung',
      'category': 'Robusta',
      'price': 65000,
      'rating': 4.5,
      'reviews': 189,
      'image': '☕',
    },
    {
      'name': 'Blend Espresso',
      'category': 'Blend',
      'price': 75000,
      'rating': 4.7,
      'reviews': 312,
      'image': '☕',
    },
    {
      'name': 'Specialty Single Origin',
      'category': 'Arabika',
      'price': 95000,
      'rating': 4.9,
      'reviews': 156,
      'image': '☕',
    },
    {
      'name': 'Robusta Strong',
      'category': 'Robusta',
      'price': 60000,
      'rating': 4.3,
      'reviews': 98,
      'image': '☕',
    },
    {
      'name': 'Blend Premium',
      'category': 'Blend',
      'price': 85000,
      'rating': 4.6,
      'reviews': 203,
      'image': '☕',
    },
    {
      'name': 'Arabika Java',
      'category': 'Arabika',
      'price': 78000,
      'rating': 4.7,
      'reviews': 167,
      'image': '☕',
    },
    {
      'name': 'Robusta Blend',
      'category': 'Blend',
      'price': 70000,
      'rating': 4.4,
      'reviews': 145,
      'image': '☕',
    },
  ];

  /// Cek apakah koleksi 'products' kosong.
  /// Jika kosong → tulis semua data awal ke Firestore sekaligus (batch write).
  Future<void> seedInitialDataIfEmpty() async {
    try {
      final snap = await _col.limit(1).get();
      if (snap.docs.isNotEmpty) return; // sudah ada data, skip

      final batch = _db.batch();
      final now = DateTime.now();

      for (var i = 0; i < _initialProducts.size; i++) {
        final data = Map<String, dynamic>.from(_initialProducts[i]);
        data['createdAt'] = Timestamp.fromDate(
          now.subtract(Duration(seconds: _initialProducts.length - i)),
        );
        batch.set(_col.doc(), data);
      }

      await batch.commit();
    } catch (e) {
      // Jika seed gagal (misal offline), app tetap jalan
      // Data akan terisi saat koneksi tersambung kembali
    }
  }

  // ─────────────────────────────────────────────────────────
  // READ  – stream realtime, UI otomatis refresh saat data berubah
  // ─────────────────────────────────────────────────────────

  Stream<List<Product>> watchAll() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Product.fromFirestore).toList());
  }

  // ─────────────────────────────────────────────────────────
  // CREATE
  // ─────────────────────────────────────────────────────────

  Future<void> create({
    required String name,
    required String category,
    required int price,
    required double rating,
    required int reviews,
  }) async {
    await _col.add({
      'name': name,
      'category': category,
      'price': price,
      'rating': rating,
      'reviews': reviews,
      'image': '☕',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ─────────────────────────────────────────────────────────
  // UPDATE
  // ─────────────────────────────────────────────────────────

  Future<void> update({
    required String id,
    required String name,
    required String category,
    required int price,
    required double rating,
    required int reviews,
  }) async {
    await _col.doc(id).update({
      'name': name,
      'category': category,
      'price': price,
      'rating': rating,
      'reviews': reviews,
    });
  }

  // ─────────────────────────────────────────────────────────
  // DELETE
  // ─────────────────────────────────────────────────────────

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}

extension on List {
  int get size => length;
}