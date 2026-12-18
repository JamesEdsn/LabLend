import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/alat_model.dart';
import '../providers/peminjaman_notifier.dart';

class AslabInventarisScreen extends ConsumerStatefulWidget {
  const AslabInventarisScreen({super.key});

  @override
  ConsumerState<AslabInventarisScreen> createState() =>
      _AslabInventarisScreenState();
}

class _AslabInventarisScreenState extends ConsumerState<AslabInventarisScreen> {
  bool _isSaving = false;

  Future<void> _refresh() async {
    await ref.read(peminjamanProvider.notifier).fetchAlat();
  }

  Future<void> _showAlatForm({Alat? alat}) async {
    final isEditing = alat != null;
    final formKey = GlobalKey<FormState>();

    String nama = alat?.nama ?? '';
    String kategori = alat?.kategori ?? '';
    int stok = alat?.stokTotal ?? 0;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Data Alat' : 'Tambah Alat'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: nama,
                    decoration: const InputDecoration(
                      labelText: 'Nama Alat',
                      border: OutlineInputBorder(),
                    ),
                    onSaved: (value) {
                      nama = value?.trim() ?? '';
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama alat wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: kategori,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    onSaved: (value) {
                      kategori = value?.trim() ?? '';
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Kategori wajib diisi';
                      }
                      return null;
                    },
                  ),
                  if (!isEditing) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: '',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Stok',
                        border: OutlineInputBorder(),
                      ),
                      onSaved: (value) {
                        stok = int.tryParse(value ?? '') ?? 0;
                      },
                      validator: (value) {
                        final jumlah = int.tryParse(value ?? '');

                        if (jumlah == null || jumlah < 0) {
                          return 'Masukkan jumlah stok yang valid';
                        }

                        return null;
                      },
                    ),
                  ],
                  if (isEditing) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Stok total: ${alat.stokTotal} | '
                      'Tersedia: ${alat.stokTersedia}',
                      style: const TextStyle(color: Colors.blueGrey),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Stok tidak diubah melalui form edit ini.',
                      style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;

                formKey.currentState!.save();

                Navigator.pop(dialogContext, {
                  'nama': nama,
                  'kategori': kategori,
                  'stokTotal': stok,
                });
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (result == null || !mounted) return;

    setState(() => _isSaving = true);

    try {
      final repository = ref.read(peminjamanRepositoryProvider);

      if (isEditing) {
        await repository.updateAlat(
          id: alat.id,
          nama: result['nama'] as String,
          kategori: result['kategori'] as String,
          stokTotal: alat.stokTotal,
          stokTersedia: alat.stokTersedia,
        );
      } else {
        final jumlahStok = result['stokTotal'] as int;

        await repository.createAlat(
          nama: result['nama'] as String,
          kategori: result['kategori'] as String,
          stokTotal: jumlahStok,
          stokTersedia: jumlahStok,
        );
      }

      if (!mounted) return;

      await _refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Data alat berhasil diperbarui'
                : 'Alat berhasil ditambahkan',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan data: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteAlat(Alat alat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Alat'),
        content: Text('Yakin ingin menghapus ${alat.nama}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);

    try {
      await ref.read(peminjamanRepositoryProvider).deleteAlat(alat.id);

      if (!mounted) return;

      await _refresh();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Alat berhasil dihapus')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menghapus alat: '
            '${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryState = ref.watch(peminjamanProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text(
          'Manajemen Inventaris',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isSaving ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSaving ? null : () => _showAlatForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Alat'),
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator())
          : switch (inventoryState.status) {
              PeminjamanStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              PeminjamanStatus.error => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        inventoryState.errorMessage ??
                            'Gagal mengambil data inventaris',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _refresh,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              PeminjamanStatus.empty => const Center(
                child: Text('Belum ada data inventaris.'),
              ),
              PeminjamanStatus.loaded => RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: inventoryState.alat.length,
                  itemBuilder: (context, index) {
                    final alat = inventoryState.alat[index];

                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFEFF6FF),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        title: Text(
                          alat.nama,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Kategori: ${alat.kategori}\n'
                            'Stok total: ${alat.stokTotal}\n'
                            'Stok tersedia: ${alat.stokTersedia}',
                          ),
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _showAlatForm(alat: alat);
                            } else if (value == 'delete') {
                              _deleteAlat(alat);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            },
    );
  }
}
