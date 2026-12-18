import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:lablend/features/auth/providers/auth_notifier.dart';
import 'package:lablend/features/auth/providers/auth_state.dart';
import 'package:lablend/features/peminjaman/providers/peminjaman_notifier.dart';
import 'package:lablend/features/peminjaman/providers/riwayat_peminjaman_notifier.dart';
import 'package:lablend/features/peminjaman/repositories/peminjaman_repository.dart';
import 'package:lablend/features/peminjaman/services/api_service.dart';

final testRecord = <String, dynamic>{
  'id': 'test-1',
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

http.Response listResponse(List<Map<String, dynamic>> records) {
  return http.Response(
    jsonEncode({'success': true, 'data': records}),
    200,
    headers: {'content-type': 'application/json'},
  );
}

class _AuthenticatedAuthNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return AuthState(status: AuthStatus.authenticated);
  }
}

void main() {
  late MockClient client;
  late ProviderContainer container;

  void setup(Future<http.Response> Function(http.Request) handler) {
    client = MockClient(handler);

    final repository = PeminjamanRepository(
      api: ApiService(client: client, tokenProvider: () async => 'test-token'),
    );

    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authProvider.overrideWith(() => _AuthenticatedAuthNotifier()),
        peminjamanRepositoryProvider.overrideWithValue(repository),
      ],
    );

    addTearDown(() {
      container.dispose();
      client.close();
    });
  }

  test(
    'berhasil memuat riwayat saat provider pertama kali dijalankan',
    () async {
      setup((_) async => listResponse([testRecord]));

      final records = await container.read(riwayatPeminjamanProvider.future);

      expect(records, hasLength(1));
      expect(records.first.id, 'test-1');
      expect(records.first.alat, 'ESP32 Development Board');
      expect(records.first.jumlah, 2);
      expect(records.first.items.first.alatId, 'alat-1');
    },
  );

  test('refreshRiwayat memperbarui data dari API', () async {
    var requestCount = 0;

    setup((_) async {
      requestCount++;

      if (requestCount == 1) {
        return listResponse([testRecord]);
      }

      final updatedRecord = {
        ...testRecord,
        'items': [
          {
            'alatId': 'alat-1',
            'jumlah': 5,
            'alat': {'id': 'alat-1', 'nama': 'ESP32 Development Board'},
          },
        ],
      };

      return listResponse([updatedRecord]);
    });

    await container.read(riwayatPeminjamanProvider.future);

    await container.read(riwayatPeminjamanProvider.notifier).refreshRiwayat();

    final records = container.read(riwayatPeminjamanProvider).requireValue;

    expect(requestCount, 2);
    expect(records.first.jumlah, 5);
  });

  test('refreshRiwayat menampilkan error ketika API gagal', () async {
    var requestCount = 0;

    setup((_) async {
      requestCount++;

      if (requestCount == 1) {
        return listResponse([testRecord]);
      }

      return http.Response('Server Error', 503);
    });

    await container.read(riwayatPeminjamanProvider.future);

    await container.read(riwayatPeminjamanProvider.notifier).refreshRiwayat();

    expect(container.read(riwayatPeminjamanProvider).hasError, isTrue);
  });

  test(
    'cancelPeminjaman mengirim request pembatalan lalu refresh riwayat',
    () async {
      var cancelCalled = false;
      var getCount = 0;

      setup((request) async {
        if (request.method == 'POST' &&
            request.url.path.endsWith('/peminjaman/test-1/cancel')) {
          cancelCalled = true;

          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'id': 'test-1', 'status': 'CANCELLED'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.method == 'GET' &&
            request.url.path.endsWith('/peminjaman')) {
          getCount++;

          if (getCount == 1) {
            return listResponse([testRecord]);
          }

          return listResponse([
            {...testRecord, 'status': 'CANCELLED'},
          ]);
        }

        return http.Response('Not Found', 404);
      });

      await container.read(riwayatPeminjamanProvider.future);

      await container
          .read(riwayatPeminjamanProvider.notifier)
          .cancelPeminjaman('test-1');

      final records = container.read(riwayatPeminjamanProvider).requireValue;

      expect(cancelCalled, isTrue);
      expect(getCount, 2);
      expect(records, hasLength(1));
      expect(records.first.status, 'CANCELLED');
    },
  );

  test(
    'cancelPeminjaman tidak mengubah state jika pembatalan API gagal',
    () async {
      setup((request) async {
        if (request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Gagal membatalkan peminjaman',
            }),
            500,
            headers: {'content-type': 'application/json'},
          );
        }

        return listResponse([testRecord]);
      });

      await container.read(riwayatPeminjamanProvider.future);

      await expectLater(
        container
            .read(riwayatPeminjamanProvider.notifier)
            .cancelPeminjaman('test-1'),
        throwsException,
      );

      final records = container.read(riwayatPeminjamanProvider).requireValue;

      expect(records, hasLength(1));
      expect(records.first.id, 'test-1');
      expect(records.first.status, 'PENDING');
    },
  );
}
