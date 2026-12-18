import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lablend/features/peminjaman/models/peminjaman_model.dart';
import 'package:lablend/features/peminjaman/services/api_service.dart';

void main() {
  final validRecord = <String, dynamic>{
    'id': 'edge-1',
    'tanggalKembali': '2026-12-25',
    'status': 'PENDING',
    'items': [
      {
        'alatId': 'alat-1',
        'jumlah': 2,
        'alat': {'id': 'alat-1', 'nama': 'ESP32 Development Board'},
      },
    ],
  };

  ApiService createService(
    http.Client client, {
    Future<String?> Function()? tokenProvider,
  }) {
    return ApiService(
      client: client,
      tokenProvider: tokenProvider ?? () async => 'test-token',
    );
  }

  group('GET API edge cases', () {
    test('rejects response when success is false', () async {
      final service = createService(
        MockClient(
          (_) async =>
              http.Response(jsonEncode({'success': false, 'data': []}), 200),
        ),
      );

      await expectLater(
        service.fetchPeminjaman(),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });

    test('rejects response when data is not a list', () async {
      final service = createService(
        MockClient(
          (_) async =>
              http.Response(jsonEncode({'success': true, 'data': {}}), 200),
        ),
      );

      await expectLater(
        service.fetchPeminjaman(),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });

    test('rejects a record that is not a JSON object', () async {
      final service = createService(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': ['invalid-record'],
            }),
            200,
          ),
        ),
      );

      await expectLater(
        service.fetchPeminjaman(),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });
  });

  group('POST API edge cases', () {
    test('accepts HTTP 200 as a successful creation response', () async {
      final service = createService(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'success': true, 'data': validRecord}),
            200,
          ),
        ),
      );

      final result = await service.createPeminjaman(
        alatId: 'alat-1',
        jumlah: 2,
        tanggalKembali: '2026-12-25',
      );

      expect(result.id, 'edge-1');
      expect(result.alat, 'ESP32 Development Board');
      expect(result.jumlah, 2);

      service.dispose();
    });

    test('rejects response when success is false', () async {
      final service = createService(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'success': false, 'message': 'Request rejected'}),
            201,
          ),
        ),
      );

      await expectLater(
        service.createPeminjaman(
          alatId: 'alat-1',
          jumlah: 1,
          tanggalKembali: '2026-12-25',
        ),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });

    test('rejects response when data is not a JSON object', () async {
      final service = createService(
        MockClient(
          (_) async =>
              http.Response(jsonEncode({'success': true, 'data': []}), 201),
        ),
      );

      await expectLater(
        service.createPeminjaman(
          alatId: 'alat-1',
          jumlah: 1,
          tanggalKembali: '2026-12-25',
        ),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });

    test('rejects malformed JSON in successful response', () async {
      final service = createService(
        MockClient((_) async => http.Response('{invalid-json', 201)),
      );

      await expectLater(
        service.createPeminjaman(
          alatId: 'alat-1',
          jumlah: 1,
          tanggalKembali: '2026-12-25',
        ),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });

    test('rejects HTTP failure response', () async {
      final service = createService(
        MockClient(
          (_) async => http.Response(
            jsonEncode({'success': false, 'message': 'Stok tidak mencukupi'}),
            400,
          ),
        ),
      );

      await expectLater(
        service.createPeminjaman(
          alatId: 'alat-1',
          jumlah: 10,
          tanggalKembali: '2026-12-25',
        ),
        throwsA(isA<Exception>()),
      );

      service.dispose();
    });
  });

  group('Authentication edge cases', () {
    test('GET fails when authentication token is missing', () async {
      final service = createService(
        MockClient((_) async {
          fail('Request should not be sent without a token');
        }),
        tokenProvider: () async => null,
      );

      await expectLater(service.fetchPeminjaman(), throwsA(isA<Exception>()));

      service.dispose();
    });

    test('POST fails when authentication token is empty', () async {
      final service = createService(
        MockClient((_) async {
          fail('Request should not be sent without a token');
        }),
        tokenProvider: () async => '',
      );

      await expectLater(
        service.createPeminjaman(
          alatId: 'alat-1',
          jumlah: 1,
          tanggalKembali: '2026-12-25',
        ),
        throwsA(isA<Exception>()),
      );

      service.dispose();
    });

    test('PUT fails because the endpoint is unsupported', () async {
      final service = createService(
        MockClient((_) async {
          fail('No HTTP request should be sent for unsupported PUT');
        }),
        tokenProvider: () async => null,
      );

      await expectLater(
        service.updatePeminjaman(Peminjaman.fromJson(validRecord)),
        throwsA(isA<UnsupportedError>()),
      );

      service.dispose();
    });

    test('DELETE fails when authentication token is missing', () async {
      final service = createService(
        MockClient((_) async {
          fail('Request should not be sent without a token');
        }),
        tokenProvider: () async => null,
      );

      await expectLater(
        service.deletePeminjaman('edge-1'),
        throwsA(isA<Exception>()),
      );

      service.dispose();
    });
  });

  group('Status action edge cases', () {
    test('cancel fails when the server returns HTTP failure', () async {
      final service = createService(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': false,
              'message': 'Cannot cancel this request',
            }),
            400,
          ),
        ),
      );

      await expectLater(
        service.cancelPeminjaman('edge-1'),
        throwsA(isA<Exception>()),
      );

      service.dispose();
    });

    test('reject fails when response data is invalid', () async {
      final service = createService(
        MockClient(
          (_) async =>
              http.Response(jsonEncode({'success': true, 'data': []}), 200),
        ),
      );

      await expectLater(
        service.rejectPeminjaman('edge-1', reason: 'Stok tidak tersedia'),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });
  });
}
