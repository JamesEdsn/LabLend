import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_notifier.dart';
import '../../auth/providers/auth_state.dart';
import '../models/peminjaman_model.dart';
import 'peminjaman_notifier.dart';

final riwayatPeminjamanProvider =
    AsyncNotifierProvider<RiwayatPeminjamanNotifier, List<Peminjaman>>(
      RiwayatPeminjamanNotifier.new,
    );

class RiwayatPeminjamanNotifier extends AsyncNotifier<List<Peminjaman>> {
  @override
  Future<List<Peminjaman>> build() async {
    final authState = ref.watch(authProvider);

    if (authState.status != AuthStatus.authenticated) {
      return [];
    }

    final repository = ref.read(peminjamanRepositoryProvider);

    return repository.fetchPeminjaman();
  }

  // Mengambil ulang data peminjaman dari backend.
  Future<void> refreshRiwayat() async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    state = const AsyncLoading();

    final result = await AsyncValue.guard(() => repository.fetchPeminjaman());

    if (!ref.mounted) return;

    state = result;
  }

  // Memperbarui data riwayat dan stok inventaris.
  Future<void> _refreshData() async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    final result = await AsyncValue.guard(() => repository.fetchPeminjaman());

    if (!ref.mounted) return;

    state = result;

    // Perbarui stok inventaris dari backend.
    await ref.read(peminjamanProvider.notifier).fetchAlat();
  }

  // STUDENT: membatalkan permintaan peminjaman.
  Future<void> cancelPeminjaman(String id) async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    await repository.cancelPeminjaman(id);

    await _refreshData();
  }

  // ASLAB: menyetujui permintaan peminjaman.
  Future<void> approvePeminjaman(String id) async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    await repository.approvePeminjaman(id);

    await _refreshData();
  }

  // ASLAB: menolak permintaan peminjaman.
  Future<void> rejectPeminjaman(String id, {required String reason}) async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    await repository.rejectPeminjaman(id, reason: reason);

    await _refreshData();
  }

  // ASLAB: menyerahkan alat kepada mahasiswa.
  Future<void> handoverPeminjaman(String id) async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    await repository.handoverPeminjaman(id);

    await _refreshData();
  }

  // STUDENT: mengajukan pengembalian alat.
  Future<void> requestReturn(String id) async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    await repository.requestReturn(id);

    await _refreshData();
  }

  // ASLAB: memeriksa kondisi barang yang dikembalikan.
  Future<void> inspectReturn({
    required String id,
    required List<Map<String, dynamic>> items,
    String? catatanPengembalian,
  }) async {
    if (!ref.mounted) return;

    final repository = ref.read(peminjamanRepositoryProvider);

    await repository.inspectReturn(
      id: id,
      items: items,
      catatanPengembalian: catatanPengembalian,
    );

    await _refreshData();
  }
}
