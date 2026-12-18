import 'package:flutter/material.dart';

import '../models/peminjaman_model.dart';

const Color _primary = Color(0xFF356AE6);
const Color _navy = Color(0xFF172B4D);
const Color _muted = Color(0xFF718096);
const Color _border = Color(0xFFE2E8F0);
const Color _background = Color(0xFFF8FAFC);

class EditPeminjamanDialog extends StatelessWidget {
  final Peminjaman record;

  const EditPeminjamanDialog({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      title: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF4FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: _primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Text(
              'Detail Peminjaman',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _navy,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Berikut adalah informasi peminjaman Anda.',
              style: TextStyle(fontSize: 13, height: 1.5, color: _muted),
            ),
            const SizedBox(height: 22),
            _buildDetail(
              label: 'Nama Alat',
              value: record.alat,
              icon: Icons.inventory_2_outlined,
            ),
            const SizedBox(height: 18),
            _buildDetail(
              label: 'Jumlah',
              value: record.jumlah.toString(),
              icon: Icons.numbers_rounded,
            ),
            const SizedBox(height: 18),
            _buildDetail(
              label: 'Tanggal Kembali',
              value: record.tanggalKembali,
              icon: Icons.calendar_month_outlined,
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: const Text(
            'Tutup',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildDetail({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _navy,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          decoration: BoxDecoration(
            color: _background,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: _muted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: _navy,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
