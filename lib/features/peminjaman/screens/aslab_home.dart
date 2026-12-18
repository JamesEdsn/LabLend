import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_notifier.dart';
import 'aslab_permintaan_screen.dart';
import 'aslab_inventaris_screen.dart';
import 'aslab_pengembalian_screen.dart';

class AslabHome extends ConsumerWidget {
  const AslabHome({super.key});

  Future<void> _logout(WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'LabLend - Dashboard ASLAB',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _logout(ref),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Halo, ${user?.nama ?? 'Asisten Laboratorium'}!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Selamat datang di dashboard Asisten Laboratorium.',
              style: TextStyle(color: Colors.blueGrey),
            ),
            const SizedBox(height: 24),
            const Text(
              'Menu Utama',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Menu Permintaan Peminjaman
            _buildMenuCard(
              icon: Icons.assignment_outlined,
              title: 'Permintaan Peminjaman',
              subtitle: 'Periksa pengajuan peminjaman mahasiswa.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AslabPermintaanScreen(),
                  ),
                );
              },
            ),

            // Menu Manajemen Inventaris
            _buildMenuCard(
              icon: Icons.inventory_2_outlined,
              title: 'Manajemen Inventaris',
              subtitle: 'Pantau kondisi dan stok peralatan laboratorium.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AslabInventarisScreen(),
                  ),
                );
              },
            ),

            // Menu Pengembalian Alat
            _buildMenuCard(
              icon: Icons.assignment_return_outlined,
              title: 'Pengembalian Alat',
              subtitle: 'Kelola pemeriksaan pengembalian alat.',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AslabPengembalianScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon, color: const Color(0xFF2563EB), size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
