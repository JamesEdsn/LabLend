import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/alat_model.dart';
import '../repositories/peminjaman_repository.dart';

enum PeminjamanStatus { loading, loaded, empty, error }

class PeminjamanState {
  final PeminjamanStatus status;
  final List<Alat> alat;
  final String? errorMessage;
  final bool isSubmitting;

  const PeminjamanState({
    this.status = PeminjamanStatus.loading,
    this.alat = const [],
    this.errorMessage,
    this.isSubmitting = false,
  });

  PeminjamanState copyWith({
    PeminjamanStatus? status,
    List<Alat>? alat,
    String? errorMessage,
    bool? isSubmitting,
    bool clearError = false,
  }) {
    return PeminjamanState(
      status: status ?? this.status,
      alat: alat ?? this.alat,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

final peminjamanRepositoryProvider = Provider<PeminjamanRepository>((ref) {
  final repository = PeminjamanRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

final peminjamanProvider =
    NotifierProvider<PeminjamanNotifier, PeminjamanState>(
      PeminjamanNotifier.new,
    );

class PeminjamanNotifier extends Notifier<PeminjamanState> {
  late final PeminjamanRepository repository;

  @override
  PeminjamanState build() {
    repository = ref.read(peminjamanRepositoryProvider);

    Future.microtask(fetchAlat);

    return const PeminjamanState(status: PeminjamanStatus.loading);
  }

  Future<void> fetchAlat() async {
    if (!ref.mounted) return;

    state = state.copyWith(status: PeminjamanStatus.loading, clearError: true);

    try {
      final data = await repository.fetchAlat();

      if (!ref.mounted) return;

      if (data.isEmpty) {
        state = state.copyWith(
          status: PeminjamanStatus.empty,
          alat: [],
          clearError: true,
        );
      } else {
        state = state.copyWith(
          status: PeminjamanStatus.loaded,
          alat: data,
          clearError: true,
        );
      }
    } catch (e) {
      if (!ref.mounted) return;

      state = state.copyWith(
        status: PeminjamanStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ==========================================
  // MANAJEMEN INVENTARIS
  // ==========================================

  // Menambahkan alat inventaris.
  Future<Alat> createAlat({
    required String nama,
    required String kategori,
    required int stokTotal,
    required int stokTersedia,
    String? deskripsi,
  }) async {
    final result = await ref
        .read(peminjamanRepositoryProvider)
        .createAlat(
          nama: nama,
          kategori: kategori,
          stokTotal: stokTotal,
          stokTersedia: stokTersedia,
          deskripsi: deskripsi,
        );

    await fetchAlat();

    return result;
  }

  // Mengedit alat inventaris.
  Future<Alat> updateAlat({
    required String id,
    required String nama,
    required String kategori,
    required int stokTotal,
    required int stokTersedia,
    String? deskripsi,
  }) async {
    final result = await ref
        .read(peminjamanRepositoryProvider)
        .updateAlat(
          id: id,
          nama: nama,
          kategori: kategori,
          stokTotal: stokTotal,
          stokTersedia: stokTersedia,
          deskripsi: deskripsi,
        );

    await fetchAlat();

    return result;
  }

  // Menghapus alat inventaris.
  Future<void> deleteAlat(String id) async {
    await ref.read(peminjamanRepositoryProvider).deleteAlat(id);

    await fetchAlat();
  }

  Future<bool> submitPeminjaman({
    required String alatId,
    required int jumlah,
    required String tanggalKembali,
  }) async {
    if (!ref.mounted || state.isSubmitting) {
      return false;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      await repository.submitPeminjaman(
        alatId: alatId,
        jumlah: jumlah,
        tanggalKembali: tanggalKembali,
      );

      if (!ref.mounted) return false;

      // Muat ulang stok dari database.
      await fetchAlat();

      if (!ref.mounted) return false;

      // Jika refresh gagal, pengajuan tetap sudah berhasil dibuat.
      return true;
    } catch (e) {
      if (!ref.mounted) return false;

      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );

      return false;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false);
      }
    }
  }
}
