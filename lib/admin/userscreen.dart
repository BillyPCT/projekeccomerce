import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminUserScreen extends StatelessWidget {
  const AdminUserScreen({super.key});

  Future<void> _toggleActive(String uid, bool current) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'isActive': !current,
    });
  }

  Future<void> _changeRole(BuildContext context, String uid, String currentRole) async {
    final newRole = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Ubah Peran Pengguna'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'buyer'),
            child: Row(
              children: [
                Icon(
                  currentRole == 'buyer' ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: const Color(0xFF6F4E37),
                ),
                const SizedBox(width: 8),
                const Text('Pembeli (buyer)'),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'admin'),
            child: Row(
              children: [
                Icon(
                  currentRole == 'admin' ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: const Color(0xFF6F4E37),
                ),
                const SizedBox(width: 8),
                const Text('Admin'),
              ],
            ),
          ),
        ],
      ),
    );

    if (newRole != null && newRole != currentRole) {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'role': newRole,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(title: const Text('Hak Akses Pengguna')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text('Belum ada pengguna terdaftar',
                  style: TextStyle(color: Color(0xFF999999))),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final uid = docs[index].id;
              final role = (data['role'] as String?) ?? 'buyer';
              final isActive = (data['isActive'] as bool?) ?? true;
              final isSelf = uid == currentUid;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(0xFF6F4E37),
                            child: Text(
                              (data['email'] ?? '?')
                                  .toString()
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (data['name'] ?? '').toString().isNotEmpty
                                      ? data['name']
                                      : (data['email'] ?? '-'),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  data['email'] ?? '-',
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFF999999)),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: role == 'admin'
                                  ? Colors.deepPurple.withOpacity(0.15)
                                  : const Color(0xFF6F4E37).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              role,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: role == 'admin'
                                    ? Colors.deepPurple
                                    : const Color(0xFF6F4E37),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  isSelf ? null : () => _changeRole(context, uid, role),
                              icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                              label: const Text('Ubah Peran'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isSelf
                                  ? null
                                  : () => _toggleActive(uid, isActive),
                              style: OutlinedButton.styleFrom(
                                foregroundColor:
                                    isActive ? Colors.red : Colors.green,
                              ),
                              icon: Icon(
                                isActive
                                    ? Icons.block_outlined
                                    : Icons.check_circle_outline,
                                size: 18,
                              ),
                              label: Text(isActive ? 'Nonaktifkan' : 'Aktifkan'),
                            ),
                          ),
                        ],
                      ),
                      if (isSelf)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Ini adalah akun Anda sendiri',
                            style: TextStyle(fontSize: 11, color: Color(0xFF999999)),
                          ),
                        ),
                    ],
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