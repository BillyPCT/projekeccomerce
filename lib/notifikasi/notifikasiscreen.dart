import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'notifikasiservice.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  Color _statusColor(String status) {
    switch (status) {
      case 'menunggu':
        return Colors.orange;
      case 'diterima':
        return Colors.blue;
      case 'diproses':
        return Colors.purple;
      case 'selesai':
        return Colors.green;
      default:
        return const Color(0xFF6F4E37);
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'menunggu':
        return Icons.hourglass_top_rounded;
      case 'diterima':
        return Icons.check_circle_outline;
      case 'diproses':
        return Icons.local_cafe_outlined;
      case 'selesai':
        return Icons.done_all_rounded;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (uid != null)
            TextButton(
              onPressed: () => NotificationService.markAllAsRead(uid),
              child: const Text(
                'Tandai semua dibaca',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
        ],
      ),
      body: uid == null
          ? const Center(child: Text('Anda belum login'))
          : StreamBuilder<QuerySnapshot>(
              stream: NotificationService.watchNotifications(uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Terjadi kesalahan: ${snapshot.error}'),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs.toList() ?? [];

                // Urutkan terbaru di atas tanpa perlu composite index Firestore.
                docs.sort((a, b) {
                  final aTime = (a.data() as Map<String, dynamic>)['createdAt']
                      as Timestamp?;
                  final bTime = (b.data() as Map<String, dynamic>)['createdAt']
                      as Timestamp?;
                  if (aTime == null || bTime == null) return 0;
                  return bTime.compareTo(aTime);
                });
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_none_rounded,
                            size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'Belum ada notifikasi',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final id = docs[index].id;
                    final status = (data['status'] as String?) ?? '';
                    final isRead = (data['isRead'] as bool?) ?? false;
                    final timestamp = data['createdAt'] as Timestamp?;

                    return Dismissible(
                      key: ValueKey(id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete_outline,
                            color: Colors.white),
                      ),
                      onDismissed: (_) => NotificationService.delete(id),
                      child: GestureDetector(
                        onTap: () {
                          if (!isRead) NotificationService.markAsRead(id);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isRead
                                ? Colors.white
                                : const Color(0xFF6F4E37).withOpacity(0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isRead
                                  ? const Color(0xFFEEEEEE)
                                  : const Color(0xFF6F4E37).withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _statusColor(status).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(_statusIcon(status),
                                    color: _statusColor(status), size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            data['title'] ?? '',
                                            style: TextStyle(
                                              fontWeight: isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.bold,
                                              fontSize: 13,
                                              color: const Color(0xFF333333),
                                            ),
                                          ),
                                        ),
                                        if (!isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: Colors.red,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      data['message'] ?? '',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF666666),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      timestamp != null
                                          ? DateFormat('dd MMM yyyy, HH:mm')
                                              .format(timestamp.toDate())
                                          : '',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF999999),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}