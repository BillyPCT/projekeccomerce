import 'package:cloud_firestore/cloud_firestore.dart';

import 'checkoutmodel.dart';

/// Service Firestore untuk transaksi checkout, mengikuti pola yang sama
/// dengan ProductService (CRUD sederhana + stream real-time).
class CheckoutService {
  final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('checkouts');

  /// Simpan satu transaksi checkout baru ke Firestore.
  Future<void> saveCheckout({
    required List<CheckoutItemModel> items,
    required int totalPrice,
    required int totalItems,
  }) async {
    await _col.add({
      'items': items.map((i) => i.toMap()).toList(),
      'totalPrice': totalPrice,
      'totalItems': totalItems,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Stream riwayat checkout secara real-time, terbaru di atas.
  Stream<List<CheckoutModel>> watchHistory() {
    return _col
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => CheckoutModel.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> deleteCheckout(String id) => _col.doc(id).delete();

  /// Hapus seluruh riwayat checkout (dipakai tombol "Kosongkan Riwayat").
  Future<void> clearHistory() async {
    final snap = await _col.get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}