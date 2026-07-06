import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../profile/usermodel.dart';
import '../profile/userservice.dart';


class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserService _userService = UserService();

  void _logout() async {
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Logout'),
          content: const Text('Apakah Anda yakin ingin keluar?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await FirebaseAuth.instance.signOut();
                if (mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/login',
                    (route) => false,
                  );
                }
              },
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text('Profil Saya'),
      ),
      // Dengarkan status login Firebase Auth secara real-time.
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF6F4E37)),
            );
          }

          final authUser = authSnapshot.data;

          if (authUser == null || authUser.email == null) {
            return _buildNotLoggedIn();
          }

          // Ambil data profil tambahan (poin, favorit, pesanan, dll) dari
          // Firestore berdasarkan email akun Firebase Auth yang sedang login.
          return StreamBuilder<UserModel?>(
            stream: _userService.watchByEmail(authUser.email!),
            builder: (context, profileSnapshot) {
              final isLoadingProfile =
                  profileSnapshot.connectionState == ConnectionState.waiting;
              final profile = profileSnapshot.data;

              return SingleChildScrollView(
                child: Column(
                  children: [
                    _buildHeader(authUser, profile, isLoadingProfile),
                    _buildStats(profile, isLoadingProfile),
                    _buildMenuSection(),
                    const SizedBox(height: 16),
                    _buildSettingsSection(),
                    const SizedBox(height: 24),
                    _buildLogoutButton(),
                    const SizedBox(height: 32),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNotLoggedIn() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Belum ada sesi login',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6F4E37),
              ),
              onPressed: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil('/login', (route) => false),
              child: const Text('Ke Halaman Login',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(User authUser, UserModel? profile, bool isLoading) {
    // Prioritas nama & foto: dokumen Firestore (bisa diedit user) →
    // data akun Firebase Auth → fallback default.
    final displayName = (profile?.name.isNotEmpty ?? false)
        ? profile!.name
        : (authUser.displayName?.isNotEmpty ?? false)
            ? authUser.displayName!
            : 'CoffeeMarket User';

    final displayEmail = authUser.email ?? profile?.email ?? '-';

    final photoUrl = (profile?.photoUrl?.isNotEmpty ?? false)
        ? profile!.photoUrl
        : authUser.photoURL;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF6F4E37),
              shape: BoxShape.circle,
              image: photoUrl != null && photoUrl.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(photoUrl),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: (photoUrl == null || photoUrl.isEmpty)
                ? const Icon(
                    Icons.person_rounded,
                    size: 50,
                    color: Colors.white,
                  )
                : null,
          ),
          const SizedBox(height: 16),
          // Name
          Text(
            displayName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF6F4E37),
            ),
          ),
          const SizedBox(height: 8),
          // Email
          Text(
            displayEmail,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF999999),
            ),
          ),
          if (!authUser.emailVerified) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Text(
                'Email belum diverifikasi',
                style: TextStyle(fontSize: 11, color: Colors.orange.shade800),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStats(UserModel? user, bool isLoading) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            icon: Icons.shopping_bag,
            label: 'Pesanan',
            value: isLoading ? '-' : '${user?.totalOrders ?? 0}',
          ),
          _StatItem(
            icon: Icons.favorite,
            label: 'Favorit',
            value: isLoading ? '-' : '${user?.totalFavorites ?? 0}',
          ),
          _StatItem(
            icon: Icons.wallet_giftcard,
            label: 'Poin',
            value: isLoading ? '-' : '${user?.points ?? 0}',
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          _MenuItemTile(
            icon: Icons.location_on_outlined,
            label: 'Alamat Pengiriman',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.payment_outlined,
            label: 'Metode Pembayaran',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.history_outlined,
            label: 'Riwayat Pesanan',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.star_outline,
            label: 'Produk Favorit',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.notifications_outlined,
            label: 'Notifikasi',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.help_outline,
            label: 'Pusat Bantuan',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          _MenuItemTile(
            icon: Icons.lock_outline,
            label: 'Ubah Password',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.privacy_tip_outlined,
            label: 'Privasi & Keamanan',
            onTap: () {},
          ),
          _MenuItemTile(
            icon: Icons.info_outline,
            label: 'Tentang Aplikasi',
            onTap: () {},
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade600,
            foregroundColor: Colors.white,
          ),
          onPressed: _logout,
          child: const Text(
            'Logout',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFFE8DCC8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF6F4E37),
            size: 28,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6F4E37),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF999999),
          ),
        ),
      ],
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLast;

  const _MenuItemTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Icon(
            icon,
            color: const Color(0xFF6F4E37),
          ),
          title: Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF333333),
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: Color(0xFFCCCCCC),
          ),
          onTap: onTap,
        ),
        if (!isLast)
          Container(
            margin: const EdgeInsets.only(left: 16),
            height: 1,
            color: const Color(0xFFEEEEEE),
          ),
      ],
    );
  }
}