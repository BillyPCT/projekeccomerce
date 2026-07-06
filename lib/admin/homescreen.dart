import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../notifikasi/notifikasiservice.dart';

/// Alur status pesanan: menunggu -> diterima -> diproses -> selesai
const List<String> kOrderStatuses = ['menunggu', 'diterima', 'diproses', 'selesai'];

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: kOrderStatuses.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _nextStatus(String current) {
    final idx = kOrderStatuses.indexOf(current);
    if (idx < 0 || idx == kOrderStatuses.length - 1) return current;
    return kOrderStatuses[idx + 1];
  }

  String _nextActionLabel(String current) {
    switch (current) {
      case 'menunggu':
        return 'Verifikasi & Terima';
      case 'diterima':
        return 'Proses Pesanan';
      case 'diproses':
        return 'Tandai Selesai';
      default:
        return '';
    }
  }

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
        return Colors.grey;
    }
  }

  Future<void> _advanceStatus(
    String orderId,
    String currentStatus,
    String buyerId,
  ) async {
    final next = _nextStatus(currentStatus);
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'status': next,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Beri tahu pembeli lewat halaman notifikasi setiap kali status berubah.
    await NotificationService.createStatusUpdateNotification(
      buyerId: buyerId,
      orderId: orderId,
      newStatus: next,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text('Manajemen Pesanan'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Menunggu'),
            Tab(text: 'Diterima'),
            Tab(text: 'Diproses'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: kOrderStatuses
            .map((status) => _OrderList(
                  status: status,
                  statusColor: _statusColor(status),
                  actionLabel: _nextActionLabel(status),
                  onAdvance: (orderId, buyerId) =>
                      _advanceStatus(orderId, status, buyerId),
                ))
            .toList(),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final String status;
  final Color statusColor;
  final String actionLabel;
  final void Function(String orderId, String buyerId) onAdvance;

  const _OrderList({
    required this.status,
    required this.statusColor,
    required this.actionLabel,
    required this.onAdvance,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('status', isEqualTo: status)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs.toList() ?? [];

        // Urutkan terbaru di atas tanpa perlu composite index Firestore.
        docs.sort((a, b) {
          final aTime = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          final bTime = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });
        if (docs.isEmpty) {
          return Center(
            child: Text(
              'Tidak ada pesanan berstatus "$status"',
              style: const TextStyle(color: Color(0xFF999999)),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final orderId = docs[index].id;
            final buyerId = (data['buyerId'] as String?) ?? '';
            final items = (data['items'] as List<dynamic>?) ?? [];
            final total = (data['totalPrice'] ?? 0);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          data['buyerName'] ?? 'Pelanggan',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF333333),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('#$orderId',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF999999))),
                    const SizedBox(height: 8),
                    ...items.map((item) {
                      final m = item as Map<String, dynamic>;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '${m['qty'] ?? 1}x ${m['name'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF666666)),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Text(
                      'Total: Rp $total',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6F4E37),
                      ),
                    ),
                    if (actionLabel.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => onAdvance(orderId, buyerId),
                          child: Text(actionLabel),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}