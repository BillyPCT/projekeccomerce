import 'package:cloud_firestore/cloud_firestore.dart';

import 'usermodel.dart';

/// Service Firestore untuk data profil user, mengikuti pola yang sama
/// dengan ProductService / CheckoutService.
class UserService {
  final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('users');

  /// Stream data user secara real-time berdasarkan email yang sedang login
  /// (email diambil dari SharedPreferences saat login).
  /// Mengembalikan null jika belum ada dokumen user dengan email tersebut.
  Stream<UserModel?> watchByEmail(String email) {
    return _col
        .where('email', isEqualTo: email)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final doc = snap.docs.first;
      return UserModel.fromMap(doc.id, doc.data());
    });
  }

  Future<UserModel?> fetchByEmail(String email) async {
    final snap =
        await _col.where('email', isEqualTo: email).limit(1).get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return UserModel.fromMap(doc.id, doc.data());
  }
}