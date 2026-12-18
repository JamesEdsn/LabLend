import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lablend/features/peminjaman/models/peminjaman_model.dart';
import 'package:lablend/features/peminjaman/services/api_service.dart';

void main() {
  final validRecord = <String, dynamic>{
    'id': 'test-1',
    'tanggalKembali': '2026-12-25',
    'status': 'PENDING',
    'items': [
      {
        'alatId': 'alat-1',
        'jumlah': 2,
        'alat': {'id': 'alat-1', 'nama': 'Laptop'},
      },
    ],
  };

  ApiService createTestService(http.Client client) {
    return ApiService(
      client: client,
      tokenProvider: () async => 'test-jwt-token',
    );
  }

  test('GET parses a successful response', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/peminjaman');
        expect(request.headers['authorization'], 'Bearer test-jwt-token');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': [validRecord],
          }),
          200,
        );
      }),
    );

    final records = await service.fetchPeminjaman();

    expect(records, hasLength(1));
    expect(records.single.id, 'test-1');
    expect(records.single.alat, 'Laptop');
    expect(records.single.jumlah, 2);
    expect(records.single.items.single.alatId, 'alat-1');
    expect(records.single.status, 'PENDING');

    service.dispose();
  });

  test('GET returns an empty list when there is no data', () async {
    final service = createTestService(
      MockClient(
        (_) async =>
            http.Response(jsonEncode({'success': true, 'data': []}), 200),
      ),
    );

    expect(await service.fetchPeminjaman(), isEmpty);

    service.dispose();
  });

  test('GET throws when the server returns an HTTP failure', () async {
    final service = createTestService(
      MockClient((_) async => http.Response('Server error', 503)),
    );

    await expectLater(service.fetchPeminjaman(), throwsA(isA<Exception>()));

    service.dispose();
  });

  test('GET throws FormatException when JSON is malformed', () async {
    final service = createTestService(
      MockClient((_) async => http.Response('{bad json', 200)),
    );

    await expectLater(
      service.fetchPeminjaman(),
      throwsA(isA<FormatException>()),
    );

    service.dispose();
  });

  test('GET rejects invalid records in a valid JSON response', () async {
    final service = createTestService(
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

  test('POST sends the correct backend payload', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman');
        expect(request.headers['content-type'], contains('application/json'));
        expect(request.headers['authorization'], 'Bearer test-jwt-token');

        expect(jsonDecode(request.body), {
          'tanggalKembali': '2026-12-25',
          'items': [
            {'alatId': 'alat-1', 'jumlah': 2},
          ],
        });

        return http.Response(
          jsonEncode({'success': true, 'data': validRecord}),
          201,
        );
      }),
    );

    final record = await service.createPeminjaman(
      alatId: 'alat-1',
      jumlah: 2,
      tanggalKembali: '2026-12-25',
    );

    expect(record.id, 'test-1');
    expect(record.tanggalKembali, '2026-12-25');
    expect(record.items.single.alatId, 'alat-1');

    service.dispose();
  });

  test('POST accepts HTTP 200 as a successful response', () async {
    final service = createTestService(
      MockClient(
        (_) async => http.Response(
          jsonEncode({'success': true, 'data': validRecord}),
          200,
        ),
      ),
    );

    final record = await service.createPeminjaman(
      alatId: 'alat-1',
      jumlah: 2,
      tanggalKembali: '2026-12-25',
    );

    expect(record.id, 'test-1');

    service.dispose();
  });

  test('POST throws when the server rejects the request', () async {
    final service = createTestService(
      MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Data tidak valid'}),
          400,
        ),
      ),
    );

    await expectLater(
      service.createPeminjaman(
        alatId: 'alat-1',
        jumlah: 0,
        tanggalKembali: '2026-12-25',
      ),
      throwsA(isA<Exception>()),
    );

    service.dispose();
  });

  test('POST cancel sends the correct endpoint', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman/test-1/cancel');
        expect(request.headers['authorization'], 'Bearer test-jwt-token');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {...validRecord, 'status': 'CANCELLED'},
          }),
          200,
        );
      }),
    );

    final record = await service.cancelPeminjaman('test-1');

    expect(record.status, 'CANCELLED');

    service.dispose();
  });

  test('POST approve sends the correct endpoint', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman/test-1/approve');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {...validRecord, 'status': 'APPROVED'},
          }),
          200,
        );
      }),
    );

    final record = await service.approvePeminjaman('test-1');

    expect(record.status, 'APPROVED');

    service.dispose();
  });

  test('POST reject sends the rejection reason', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman/test-1/reject');
        expect(jsonDecode(request.body), {'reason': 'Stok tidak mencukupi'});

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {...validRecord, 'status': 'REJECTED'},
          }),
          200,
        );
      }),
    );

    final record = await service.rejectPeminjaman(
      'test-1',
      reason: 'Stok tidak mencukupi',
    );

    expect(record.status, 'REJECTED');

    service.dispose();
  });

  test('POST handover sends the correct endpoint', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman/test-1/handover');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {...validRecord, 'status': 'BORROWED'},
          }),
          200,
        );
      }),
    );

    final record = await service.handoverPeminjaman('test-1');

    expect(record.status, 'BORROWED');

    service.dispose();
  });

  test('POST return request sends the correct endpoint', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman/test-1/return-request');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {...validRecord, 'status': 'RETURN_REQUESTED'},
          }),
          200,
        );
      }),
    );

    final record = await service.requestReturn('test-1');

    expect(record.status, 'RETURN_REQUESTED');

    service.dispose();
  });

  test('PUT is unsupported because backend has no edit endpoint', () async {
    final service = createTestService(
      MockClient((_) async {
        fail('No HTTP request should be sent for unsupported PUT');
      }),
    );

    await expectLater(
      service.updatePeminjaman(Peminjaman.fromJson(validRecord)),
      throwsA(isA<UnsupportedError>()),
    );

    service.dispose();
  });

  test('DELETE compatibility method sends POST cancel', () async {
    final service = createTestService(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/peminjaman/test-1/cancel');

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {...validRecord, 'status': 'CANCELLED'},
          }),
          200,
        );
      }),
    );

    await expectLater(service.deletePeminjaman('test-1'), completes);

    service.dispose();
  });

  test('DELETE compatibility method throws on HTTP failure', () async {
    final service = createTestService(
      MockClient((_) async => http.Response('Not found', 404)),
    );

    await expectLater(
      service.deletePeminjaman('missing-id'),
      throwsA(isA<Exception>()),
    );

    service.dispose();
  });
}
