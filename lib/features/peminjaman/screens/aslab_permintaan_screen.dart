import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../peminjaman/models/peminjaman_model.dart';
import '../../peminjaman/providers/riwayat_peminjaman_notifier.dart';

class AslabPermintaanScreen extends ConsumerWidget {
  const AslabPermintaanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peminjamanAsync = ref.watch(riwayatPeminjamanProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Permintaan Peminjaman',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              ref.read(riwayatPeminjamanProvider.notifier).refreshRiwayat();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: peminjamanAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                const Text(
                  'Gagal memuat permintaan peminjaman.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    ref
                        .read(riwayatPeminjamanProvider.notifier)
                        .refreshRiwayat();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (records) {
          final pendingRecords = records
              .where((record) => record.status.toUpperCase() == 'PENDING')
              .toList();

          final approvedRecords = records
              .where((record) => record.status.toUpperCase() == 'APPROVED')
              .toList();

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(riwayatPeminjamanProvider.notifier).refreshRiwayat(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionHeader(
                  'Menunggu Persetujuan',
                  pendingRecords.length,
                  Colors.orange,
                ),
                const SizedBox(height: 12),
                if (pendingRecords.isEmpty)
                  _buildEmptySection(
                    'Tidak ada permintaan baru.',
                    'Permintaan dari Student akan muncul di sini.',
                  )
                else
                  ...pendingRecords.map(
                    (record) => _buildRequestCard(
                      context,
                      ref,
                      record,
                      isPending: true,
                    ),
                  ),
                const SizedBox(height: 28),
                _buildSectionHeader(
                  'Menunggu Penyerahan Alat',
                  approvedRecords.length,
                  Colors.blue,
                ),
                const SizedBox(height: 12),
                if (approvedRecords.isEmpty)
                  _buildEmptySection(
                    'Tidak ada alat yang menunggu penyerahan.',
                    'Peminjaman yang sudah disetujui akan muncul di sini.',
                  )
                else
                  ...approvedRecords.map(
                    (record) => _buildRequestCard(
                      context,
                      ref,
                      record,
                      isPending: false,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title, int count, Color color) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172B4D),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptySection(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          const Icon(Icons.inbox_outlined, size: 36, color: Colors.blueGrey),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(
    BuildContext context,
    WidgetRef ref,
    Peminjaman record, {
    required bool isPending,
  }) {
    final status = isPending ? 'PENDING' : 'APPROVED';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.assignment_outlined,
                  color: isPending ? Colors.orange : Colors.blue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ID: ${record.id}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                _buildStatusBadge(status),
              ],
            ),
            const Divider(height: 24),
            const Text(
              'Daftar Alat',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...record.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 18,
                      color: Colors.blueGrey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item.namaAlat)),
                    Text(
                      '${item.jumlah} unit',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: Colors.blueGrey,
                ),
                const SizedBox(width: 8),
                const Text('Tanggal kembali: '),
                Expanded(
                  child: Text(
                    record.tanggalKembali,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (isPending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _showRejectDialog(context, ref, record);
                      },
                      icon: const Icon(Icons.close),
                      label: const Text('Tolak'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _confirmApprove(context, ref, record);
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Setujui'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _confirmHandover(context, ref, record);
                  },
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Serahkan Alat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final isPending = status == 'PENDING';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (isPending ? Colors.orange : Colors.blue).withValues(
          alpha: 0.12,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: isPending ? Colors.deepOrange : Colors.blue,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _confirmApprove(
    BuildContext context,
    WidgetRef ref,
    Peminjaman record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Setujui Peminjaman?'),
        content: Text(
          'Apakah kamu yakin ingin menyetujui permintaan ${record.id}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Setujui'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(riwayatPeminjamanProvider.notifier)
          .approvePeminjaman(record.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Peminjaman disetujui. Lanjutkan dengan penyerahan alat.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyetujui peminjaman: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirmHandover(
    BuildContext context,
    WidgetRef ref,
    Peminjaman record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Serahkan Alat?'),
        content: Text(
          'Pastikan alat untuk peminjaman ${record.id} '
          'sudah diserahkan kepada Student.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Serahkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(riwayatPeminjamanProvider.notifier)
          .handoverPeminjaman(record.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Alat berhasil diserahkan. Status peminjaman menjadi BORROWED.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyerahkan alat: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    WidgetRef ref,
    Peminjaman record,
  ) async {
    String rejectionReason = '';

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak Peminjaman'),
        content: TextField(
          maxLines: 3,
          autofocus: true,
          onChanged: (value) {
            rejectionReason = value;
          },
          decoration: const InputDecoration(
            labelText: 'Alasan penolakan',
            hintText: 'Masukkan alasan penolakan...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final value = rejectionReason.trim();
              if (value.isEmpty) return;
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Tolak Peminjaman'),
          ),
        ],
      ),
    );

    if (reason == null || !context.mounted) return;

    try {
      await ref
          .read(riwayatPeminjamanProvider.notifier)
          .rejectPeminjaman(record.id, reason: reason);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Peminjaman berhasil ditolak.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menolak peminjaman: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
