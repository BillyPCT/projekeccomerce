import 'package:cloud_firestore/cloud_firestore.dart';

/// Label pesan notifikasi untuk tiap perubahan status pesanan.
const Map<String, String> kStatusNotificationMessage = {
  'diterima': 'Pesanan Anda telah diverifikasi dan diterima oleh admin.',
  'diproses': 'Pesanan Anda sedang diproses. Mohon ditunggu ya!',
  'selesai': 'Pesanan Anda telah selesai. Terima kasih telah berbelanja!',
};

class NotificationService {
  static final _db = FirebaseFirestore.instance;

  /// Dipanggil saat pembeli berhasil checkout.
  static Future<void> createOrderCreatedNotification({
    required String buyerId,
    required String orderId,
    required int totalPrice,
  }) async {
    await _db.collection('notifications').add({
      'userId': buyerId,
      'orderId': orderId,
      'title': 'Pesanan Diterima',
      'message':
          'Pesanan Anda #${orderId.substring(0, orderId.length >= 6 ? 6 : orderId.length)} '
              'senilai Rp $totalPrice telah kami terima dan sedang menunggu verifikasi admin.',
      'status': 'menunggu',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Dipanggil admin setiap kali status pesanan dimajukan.
  static Future<void> createStatusUpdateNotification({
    required String buyerId,
    required String orderId,
    required String newStatus,
  }) async {
    final shortId =
        orderId.substring(0, orderId.length >= 6 ? 6 : orderId.length);
    await _db.collection('notifications').add({
      'userId': buyerId,
      'orderId': orderId,
      'title': 'Status Pesanan #$shortId Diperbarui',
      'message': kStatusNotificationMessage[newStatus] ??
          'Status pesanan Anda telah diperbarui menjadi "$newStatus".',
      'status': newStatus,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Stream jumlah notifikasi yang belum dibaca, untuk badge lonceng.
  static Stream<int> watchUnreadCount(String uid) {
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  /// Stream daftar notifikasi milik user, tanpa orderBy agar tidak
  /// memerlukan composite index Firestore. Urutan "terbaru di atas"
  /// dilakukan di sisi client (lihat notification_screen.dart).
  static Stream<QuerySnapshot> watchNotifications(String uid) {
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .snapshots();
  }

  static Future<void> markAsRead(String notificationId) async {
    await _db
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  static Future<void> markAllAsRead(String uid) async {
    final unread = await _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final doc in unread.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  static Future<void> delete(String notificationId) async {
    await _db.collection('notifications').doc(notificationId).delete();
  }
}