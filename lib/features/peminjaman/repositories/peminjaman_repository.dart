import '../models/peminjaman_model.dart';
import '../services/api_service.dart';
import '../models/alat_model.dart';

class PeminjamanRepository {
  final bool simulateEmpty;
  final bool simulateError;
  final Duration fetchDelay;
  final Duration submitDelay;

  final ApiService _api;

  PeminjamanRepository({
    this.simulateEmpty = false,
    this.simulateError = false,
    this.fetchDelay = Duration.zero,
    this.submitDelay = Duration.zero,
    ApiService? api,
  }) : _api = api ?? ApiService();

  // ==========================================
  // INVENTARIS
  // ==========================================

  // GET: mengambil daftar inventaris.
  Future<List<Alat>> fetchAlat() async {
    await Future.delayed(fetchDelay);

    if (simulateError) {
      throw Exception('Gagal mengambil data alat');
    }

    if (simulateEmpty) {
      return [];
    }

    return _api.fetchAlat();
  }

  // CREATE: menambahkan alat inventaris.
  Future<Alat> createAlat({
    required String nama,
    required String kategori,
    required int stokTotal,
    required int stokTersedia,
    String? deskripsi,
  }) {
    return _api.createAlat(
      nama: nama,
      kategori: kategori,
      stokTotal: stokTotal,
      stokTersedia: stokTersedia,
      deskripsi: deskripsi,
    );
  }

  // UPDATE: memperbarui alat inventaris.
  Future<Alat> updateAlat({
    required String id,
    required String nama,
    required String kategori,
    required int stokTotal,
    required int stokTersedia,
    String? deskripsi,
  }) {
    return _api.updateAlat(
      id: id,
      nama: nama,
      kategori: kategori,
      stokTotal: stokTotal,
      stokTersedia: stokTersedia,
      deskripsi: deskripsi,
    );
  }

  // DELETE: menghapus alat inventaris.
  Future<void> deleteAlat(String id) {
    return _api.deleteAlat(id);
  }

  // ==========================================
  // PEMINJAMAN
  // ==========================================

  // GET: mengambil riwayat peminjaman.
  Future<List<Peminjaman>> fetchPeminjaman() {
    return _api.fetchPeminjaman();
  }

  // POST: membuat pengajuan peminjaman.
  Future<Peminjaman> createPeminjaman({
    required String alatId,
    required int jumlah,
    required String tanggalKembali,
  }) {
    return _api.createPeminjaman(
      alatId: alatId,
      jumlah: jumlah,
      tanggalKembali: tanggalKembali,
    );
  }

  // Submit peminjaman dengan delay untuk kebutuhan testing.
  Future<void> submitPeminjaman({
    required String alatId,
    required int jumlah,
    required String tanggalKembali,
  }) async {
    await Future.delayed(submitDelay);

    await createPeminjaman(
      alatId: alatId,
      jumlah: jumlah,
      tanggalKembali: tanggalKembali,
    );
  }

  // Membatalkan peminjaman.
  Future<Peminjaman> cancelPeminjaman(String id) {
    return _api.cancelPeminjaman(id);
  }

  // Menyetujui peminjaman (ASLAB).
  Future<Peminjaman> approvePeminjaman(String id) {
    return _api.approvePeminjaman(id);
  }

  // Menolak peminjaman (ASLAB).
  Future<Peminjaman> rejectPeminjaman(String id, {required String reason}) {
    return _api.rejectPeminjaman(id, reason: reason);
  }

  // Serah terima alat (ASLAB).
  Future<Peminjaman> handoverPeminjaman(String id) {
    return _api.handoverPeminjaman(id);
  }

  // Mengajukan pengembalian alat (STUDENT).
  Future<Peminjaman> requestReturn(String id) {
    return _api.requestReturn(id);
  }

  // Memeriksa pengembalian alat (ASLAB).
  Future<Peminjaman> inspectReturn({
    required String id,
    required List<Map<String, dynamic>> items,
    String? catatanPengembalian,
  }) {
    return _api.inspectReturn(
      id: id,
      items: items,
      catatanPengembalian: catatanPengembalian,
    );
  }

  // Kompatibilitas sementara dengan fungsi lama.
  @Deprecated('Gunakan cancelPeminjaman.')
  Future<void> deletePeminjaman(String id) async {
    await cancelPeminjaman(id);
  }

  @Deprecated('Backend tidak menyediakan edit pengajuan.')
  Future<void> updatePeminjaman(Peminjaman updatedRecord) {
    throw UnsupportedError('Pengajuan peminjaman tidak dapat diedit.');
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  void dispose() {
    _api.dispose();
  }
}
