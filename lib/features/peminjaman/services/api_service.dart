import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:lablend/core/services/api_config.dart';

import '../../../core/services/app_logger.dart';
import '../../../core/services/secure_storage_service.dart';
import '../models/alat_model.dart';
import '../models/peminjaman_model.dart';

class ApiService {
  static const String baseUrl = ApiConfig.baseUrl;

  final http.Client client;
  final Future<String?> Function()? tokenProvider;
  final SecureStorageService secureStorage;

  ApiService({
    http.Client? client,
    SecureStorageService? secureStorage,
    this.tokenProvider,
  }) : client = client ?? http.Client(),
       secureStorage = secureStorage ?? SecureStorageService();

  Future<Map<String, String>> _authHeaders({bool jsonContent = false}) async {
    final token = tokenProvider != null
        ? await tokenProvider!()
        : await secureStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token tidak ditemukan. Silakan login kembali.');
    }

    return {
      'Authorization': 'Bearer $token',
      if (jsonContent) 'Content-Type': 'application/json',
    };
  }

  String _extractErrorMessage(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        return decoded['message'] as String;
      }
    } catch (_) {
      // Gunakan fallback jika respons bukan JSON.
    }

    return fallback;
  }

  Map<String, dynamic> _decodeData(
    http.Response response, {
    required List<int> acceptedStatusCodes,
    required String fallback,
  }) {
    if (!acceptedStatusCodes.contains(response.statusCode)) {
      throw Exception(
        _extractErrorMessage(
          response.body,
          '$fallback: HTTP ${response.statusCode}',
        ),
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic> ||
        decoded['success'] != true ||
        decoded['data'] is! Map<String, dynamic>) {
      throw const FormatException('Format respons API tidak valid');
    }

    return decoded['data'] as Map<String, dynamic>;
  }

  // ==========================================
  // INVENTARIS
  // ==========================================

  // GET /api/alat
  Future<List<Alat>> fetchAlat() async {
    final uri = Uri.parse('$baseUrl/alat');

    try {
      AppLogger.info('GET /alat - Request started');

      final response = await client.get(uri, headers: await _authHeaders());

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(
            response.body,
            'Gagal mengambil data inventaris',
          ),
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic> ||
          decoded['success'] != true ||
          decoded['data'] is! List) {
        throw const FormatException('Format respons inventaris tidak valid');
      }

      final data = decoded['data'] as List<dynamic>;

      return data.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Format data inventaris tidak valid');
        }

        return Alat.fromJson(item);
      }).toList();
    } catch (error, stackTrace) {
      AppLogger.error(
        'GET /alat - Request failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  // POST /api/alat
  Future<Alat> createAlat({
    required String nama,
    required String kategori,
    required int stokTotal,
    required int stokTersedia,
    String? deskripsi,
  }) async {
    final response = await client.post(
      Uri.parse('$baseUrl/alat'),
      headers: await _authHeaders(jsonContent: true),
      body: jsonEncode({
        'nama': nama.trim(),
        'kategori': kategori.trim(),
        'deskripsi': deskripsi?.trim(),
        'stokTotal': stokTotal,
        'stokTersedia': stokTersedia,
      }),
    );

    final data = _decodeData(
      response,
      acceptedStatusCodes: [200, 201],
      fallback: 'Gagal menambahkan alat',
    );

    return Alat.fromJson(data);
  }

  // PUT /api/alat/:id
  Future<Alat> updateAlat({
    required String id,
    required String nama,
    required String kategori,
    required int stokTotal,
    required int stokTersedia,
    String? deskripsi,
  }) async {
    final response = await client.put(
      Uri.parse('$baseUrl/alat/${Uri.encodeComponent(id)}'),
      headers: await _authHeaders(jsonContent: true),
      body: jsonEncode({
        'nama': nama.trim(),
        'kategori': kategori.trim(),
        'deskripsi': deskripsi?.trim(),
        'stokTotal': stokTotal,
        'stokTersedia': stokTersedia,
      }),
    );

    final data = _decodeData(
      response,
      acceptedStatusCodes: [200],
      fallback: 'Gagal memperbarui alat',
    );

    return Alat.fromJson(data);
  }

  // DELETE /api/alat/:id
  Future<void> deleteAlat(String id) async {
    final response = await client.delete(
      Uri.parse('$baseUrl/alat/${Uri.encodeComponent(id)}'),
      headers: await _authHeaders(),
    );

    if (response.statusCode != 200) {
      throw Exception(
        _extractErrorMessage(response.body, 'Gagal menghapus alat'),
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw const FormatException('Format respons hapus alat tidak valid');
    }
  }

  // ==========================================
  // PEMINJAMAN
  // ==========================================

  // GET /api/peminjaman
  Future<List<Peminjaman>> fetchPeminjaman() async {
    final uri = Uri.parse('$baseUrl/peminjaman');

    try {
      AppLogger.info('GET /peminjaman - Request started');

      final response = await client.get(uri, headers: await _authHeaders());

      if (response.statusCode != 200) {
        throw Exception(
          _extractErrorMessage(
            response.body,
            'Gagal mengambil riwayat peminjaman',
          ),
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic> ||
          decoded['success'] != true ||
          decoded['data'] is! List) {
        throw const FormatException('Format respons riwayat tidak valid');
      }

      final data = decoded['data'] as List<dynamic>;

      return data.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Format data peminjaman tidak valid');
        }

        return Peminjaman.fromJson(item);
      }).toList();
    } catch (error, stackTrace) {
      AppLogger.error(
        'GET /peminjaman - Request failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  // POST /api/peminjaman
  Future<Peminjaman> createPeminjaman({
    required String alatId,
    required int jumlah,
    required String tanggalKembali,
  }) async {
    final uri = Uri.parse('$baseUrl/peminjaman');

    try {
      AppLogger.info('POST /peminjaman - Request started');

      final response = await client.post(
        uri,
        headers: await _authHeaders(jsonContent: true),
        body: jsonEncode({
          'tanggalKembali': tanggalKembali,
          'items': [
            {'alatId': alatId, 'jumlah': jumlah},
          ],
        }),
      );

      final data = _decodeData(
        response,
        acceptedStatusCodes: [201, 200],
        fallback: 'Gagal membuat pengajuan peminjaman',
      );

      AppLogger.info('POST /peminjaman - Success');

      return Peminjaman.fromJson(data);
    } catch (error, stackTrace) {
      AppLogger.error(
        'POST /peminjaman - Request failed',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  // POST /api/peminjaman/:id/cancel
  Future<Peminjaman> cancelPeminjaman(String id) async {
    return _postAction(
      id: id,
      action: 'cancel',
      fallback: 'Gagal membatalkan peminjaman',
    );
  }

  // POST /api/peminjaman/:id/approve
  Future<Peminjaman> approvePeminjaman(String id) async {
    return _postAction(
      id: id,
      action: 'approve',
      fallback: 'Gagal menyetujui peminjaman',
    );
  }

  // POST /api/peminjaman/:id/reject
  Future<Peminjaman> rejectPeminjaman(
    String id, {
    required String reason,
  }) async {
    return _postAction(
      id: id,
      action: 'reject',
      body: {'reason': reason},
      fallback: 'Gagal menolak peminjaman',
    );
  }

  // POST /api/peminjaman/:id/handover
  Future<Peminjaman> handoverPeminjaman(String id) async {
    return _postAction(
      id: id,
      action: 'handover',
      fallback: 'Gagal melakukan serah terima',
    );
  }

  // POST /api/peminjaman/:id/return-request
  Future<Peminjaman> requestReturn(String id) async {
    return _postAction(
      id: id,
      action: 'return-request',
      fallback: 'Gagal mengajukan pengembalian',
    );
  }

  // POST /api/peminjaman/:id/inspect-return
  Future<Peminjaman> inspectReturn({
    required String id,
    required List<Map<String, dynamic>> items,
    String? catatanPengembalian,
  }) async {
    return _postAction(
      id: id,
      action: 'inspect-return',
      body: {
        'items': items,
        if (catatanPengembalian != null)
          'catatanPengembalian': catatanPengembalian,
      },
      fallback: 'Gagal memeriksa pengembalian barang',
    );
  }

  // Helper untuk action peminjaman
  Future<Peminjaman> _postAction({
    required String id,
    required String action,
    required String fallback,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/peminjaman/${Uri.encodeComponent(id)}/$action',
    );

    final response = await client.post(
      uri,
      headers: await _authHeaders(jsonContent: true),
      body: jsonEncode(body ?? {}),
    );

    final data = _decodeData(
      response,
      acceptedStatusCodes: [200, 201],
      fallback: fallback,
    );

    return Peminjaman.fromJson(data);
  }

  // Backend tidak menyediakan PUT untuk mengedit pengajuan.
  @Deprecated('Backend menggunakan alur status, bukan PUT.')
  Future<void> updatePeminjaman(Peminjaman record) async {
    throw UnsupportedError(
      'Pengajuan peminjaman tidak dapat diedit melalui endpoint PUT.',
    );
  }

  // Kompatibilitas sementara: delete lama diarahkan ke pembatalan.
  @Deprecated('Gunakan cancelPeminjaman.')
  Future<void> deletePeminjaman(String id) async {
    await cancelPeminjaman(id);
  }

  void dispose() {
    AppLogger.info('ApiService disposed');
    client.close();
  }
}
