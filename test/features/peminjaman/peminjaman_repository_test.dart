import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lablend/features/peminjaman/repositories/peminjaman_repository.dart';
import 'package:lablend/features/peminjaman/services/api_service.dart';

void main() {
  final record = {
    'id': 'repo-1',
    'tanggalKembali': '2026-12-15',
    'status': 'PENDING',
    'items': [
      {
        'alatId': 'alat-1',
        'jumlah': 2,
        'alat': {'id': 'alat-1', 'nama': 'ESP32 Development Board'},
      },
    ],
  };

  PeminjamanRepository createRepository(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    final client = MockClient(handler);

    final api = ApiService(
      client: client,
      tokenProvider: () async => 'repository-test-token',
    );

    return PeminjamanRepository(api: api);
  }

  group('PeminjamanRepository READ', () {
    test('returns records from API service', () async {
      final repository = createRepository((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/peminjaman'));

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [record],
          }),
          200,
        );
      });

      final result = await repository.fetchPeminjaman();

      expect(result, hasLength(1));
      expect(result.first.id, 'repo-1');
      expect(result.first.alat, 'ESP32 Development Board');

      repository.dispose();
    });
  });

  group('PeminjamanRepository CREATE', () {
    test('forwards creation data to API service', () async {
      final repository = createRepository((request) async {
        expect(request.method, 'POST');

        final body = jsonDecode(request.body) as Map<String, dynamic>;

        expect(body['tanggalKembali'], '2026-12-15');
        expect(body['items'], [
          {'alatId': 'alat-1', 'jumlah': 2},
        ]);

        return http.Response(
          jsonEncode({'success': true, 'data': record}),
          201,
        );
      });

      final result = await repository.createPeminjaman(
        alatId: 'alat-1',
        jumlah: 2,
        tanggalKembali: '2026-12-15',
      );

      expect(result.id, 'repo-1');
      expect(result.jumlah, 2);

      repository.dispose();
    });

    test('propagates API creation errors', () async {
      final repository = createRepository((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Stok tidak mencukupi'}),
          409,
        );
      });

      await expectLater(
        repository.createPeminjaman(
          alatId: 'alat-1',
          jumlah: 99,
          tanggalKembali: '2026-12-15',
        ),
        throwsA(isA<Exception>()),
      );

      repository.dispose();
    });
  });
}
