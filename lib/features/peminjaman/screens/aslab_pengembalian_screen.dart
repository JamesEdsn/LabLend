import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/peminjaman_model.dart';
import '../providers/riwayat_peminjaman_notifier.dart';

class AslabPengembalianScreen extends ConsumerWidget {
  const AslabPengembalianScreen({super.key});

  Future<void> _showInspectionDialog(
    BuildContext context,
    WidgetRef ref,
    Peminjaman peminjaman,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _InspectionDialog(peminjaman: peminjaman),
    );

    if (result != true || !context.mounted) return;

    try {
      final items = _pendingInspectionItems;

      await ref
          .read(riwayatPeminjamanProvider.notifier)
          .inspectReturn(
            id: peminjaman.id,
            items: items,
            catatanPengembalian: _pendingInspectionNote,
          );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pemeriksaan pengembalian berhasil disimpan'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan pemeriksaan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riwayatAsync = ref.watch(riwayatPeminjamanProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text(
          'Pengembalian Alat',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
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
      body: riwayatAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  'Gagal mengambil data: $error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    ref
                        .read(riwayatPeminjamanProvider.notifier)
                        .refreshRiwayat();
                  },
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (riwayat) {
          final pengembalian = riwayat
              .where((item) => item.status == 'RETURN_REQUESTED')
              .toList();

          if (pengembalian.isEmpty) {
            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(riwayatPeminjamanProvider.notifier).refreshRiwayat(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  Icon(
                    Icons.assignment_turned_in_outlined,
                    size: 64,
                    color: Colors.blueGrey,
                  ),
                  SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Belum ada pengajuan pengembalian alat.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(riwayatPeminjamanProvider.notifier).refreshRiwayat(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: pengembalian.length,
              itemBuilder: (context, index) {
                final peminjaman = pengembalian[index];

                return Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.assignment_return_outlined,
                              color: Color(0xFF2563EB),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Menunggu Pemeriksaan',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            const Icon(
                              Icons.circle,
                              size: 9,
                              color: Colors.orange,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'ID Peminjaman: ${peminjaman.id}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Daftar Alat',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...peminjaman.items.map(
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                _showInspectionDialog(context, ref, peminjaman),
                            icon: const Icon(Icons.fact_check_outlined),
                            label: const Text('Periksa Pengembalian'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

List<Map<String, dynamic>> _pendingInspectionItems = [];
String? _pendingInspectionNote;

class _InspectionDialog extends StatefulWidget {
  final Peminjaman peminjaman;

  const _InspectionDialog({required this.peminjaman});

  @override
  State<_InspectionDialog> createState() => _InspectionDialogState();
}

class _InspectionDialogState extends State<_InspectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();

  late final List<TextEditingController> _goodControllers;
  late final List<TextEditingController> _damagedControllers;
  late final List<TextEditingController> _descriptionControllers;

  @override
  void initState() {
    super.initState();

    _goodControllers = widget.peminjaman.items
        .map((item) => TextEditingController(text: item.jumlah.toString()))
        .toList();

    _damagedControllers = widget.peminjaman.items
        .map((item) => TextEditingController(text: '0'))
        .toList();

    _descriptionControllers = widget.peminjaman.items
        .map((item) => TextEditingController())
        .toList();
  }

  @override
  void dispose() {
    _noteController.dispose();

    for (final controller in _goodControllers) {
      controller.dispose();
    }

    for (final controller in _damagedControllers) {
      controller.dispose();
    }

    for (final controller in _descriptionControllers) {
      controller.dispose();
    }

    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final items = <Map<String, dynamic>>[];

    for (var i = 0; i < widget.peminjaman.items.length; i++) {
      final item = widget.peminjaman.items[i];

      final baik = int.parse(_goodControllers[i].text);
      final rusak = int.parse(_damagedControllers[i].text);
      final deskripsi = _descriptionControllers[i].text.trim();

      if (baik + rusak != item.jumlah) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Jumlah baik dan rusak untuk ${item.namaAlat} '
              'harus berjumlah ${item.jumlah}.',
            ),
          ),
        );
        return;
      }

      if (rusak > 0 && deskripsi.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Isi deskripsi kerusakan untuk ${item.namaAlat}.'),
          ),
        );
        return;
      }

      items.add({
        'alatId': item.alatId,
        'jumlahBaik': baik,
        'jumlahRusak': rusak,
        if (rusak > 0) 'deskripsiKerusakan': deskripsi,
      });
    }

    _pendingInspectionItems = items;
    _pendingInspectionNote = _noteController.text.trim().isEmpty
        ? null
        : _noteController.text.trim();

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pemeriksaan Pengembalian'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ID Peminjaman: ${widget.peminjaman.id}',
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                ),
                const SizedBox(height: 16),
                ...List.generate(widget.peminjaman.items.length, (index) {
                  final item = widget.peminjaman.items[index];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.namaAlat,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Jumlah dipinjam: ${item.jumlah} unit',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _goodControllers[index],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah kondisi baik',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final number = int.tryParse(value ?? '');

                            if (number == null || number < 0) {
                              return 'Masukkan jumlah yang valid';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _damagedControllers[index],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah kondisi rusak',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final number = int.tryParse(value ?? '');

                            if (number == null || number < 0) {
                              return 'Masukkan jumlah yang valid';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _descriptionControllers[index],
                          decoration: const InputDecoration(
                            labelText: 'Deskripsi kerusakan (jika ada)',
                            hintText: 'Contoh: Kabel terkelupas',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(),
                TextFormField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'Catatan pengembalian (opsional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Simpan Pemeriksaan'),
        ),
      ],
    );
  }
}
