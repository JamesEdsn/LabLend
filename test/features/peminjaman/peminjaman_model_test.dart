import 'package:flutter_test/flutter_test.dart';

import 'package:lablend/features/peminjaman/models/peminjaman_model.dart';
import 'package:lablend/features/peminjaman/validation/peminjaman_validation.dart';

void main() {
  final validJson = <String, dynamic>{
    'id': 'test-1',
    'tanggalKembali': '2026-11-15',
    'status': 'PENDING',
    'items': [
      {
        'alatId': 'alat-1',
        'jumlah': 2,
        'alat': {'id': 'alat-1', 'nama': 'Laptop'},
      },
    ],
  };

  group('isValidTanggalKembali', () {
    test('accepts a real date in YYYY-MM-DD format', () {
      expect(isValidTanggalKembali('2026-11-15'), isTrue);
    });

    test('rejects a date written in a different format', () {
      expect(isValidTanggalKembali('15-11-2026'), isFalse);
      expect(isValidTanggalKembali('15 November 2026'), isFalse);
    });

    test('rejects impossible calendar dates', () {
      expect(isValidTanggalKembali('2026-02-30'), isFalse);
      expect(isValidTanggalKembali('2026-13-01'), isFalse);
    });
  });

  group('Peminjaman.fromJson', () {
    test('parses a valid borrowing record', () {
      final record = Peminjaman.fromJson(validJson);

      expect(record.id, 'test-1');
      expect(record.tanggalKembali, '2026-11-15');
      expect(record.status, 'PENDING');
      expect(record.items, hasLength(1));
      expect(record.items.first.alatId, 'alat-1');
      expect(record.items.first.namaAlat, 'Laptop');
      expect(record.items.first.jumlah, 2);
    });

    test('supports multiple borrowing items', () {
      final json = {
        ...validJson,
        'items': [
          {
            'alatId': 'alat-1',
            'jumlah': 2,
            'alat': {'id': 'alat-1', 'nama': 'Laptop'},
          },
          {
            'alatId': 'alat-2',
            'jumlah': 1,
            'alat': {'id': 'alat-2', 'nama': 'Arduino Uno'},
          },
        ],
      };

      final record = Peminjaman.fromJson(json);

      expect(record.items, hasLength(2));
      expect(record.alat, contains('Laptop'));
      expect(record.alat, contains('Arduino Uno'));
      expect(record.jumlah, 3);
    });

    test('maps item data into compatibility fields', () {
      final record = Peminjaman.fromJson(validJson);

      expect(record.alat, 'Laptop');
      expect(record.jumlah, 2);
    });

    test('parses a record with no items', () {
      final record = Peminjaman.fromJson({
        'id': 'test-empty',
        'tanggalKembali': '2026-11-15',
        'status': 'PENDING',
        'items': [],
      });

      expect(record.id, 'test-empty');
      expect(record.items, isEmpty);
      expect(record.jumlah, 0);
    });
  });

  group('Peminjaman serialization', () {
    test('converts borrowing record to JSON', () {
      final record = Peminjaman.fromJson(validJson);
      final json = record.toJson();

      expect(json['id'], 'test-1');
      expect(json['tanggalKembali'], '2026-11-15');
      expect(json['status'], 'PENDING');
      expect(json['items'], isA<List>());

      final items = json['items'] as List;
      expect(items, hasLength(1));

      final firstItem = items.first as Map<String, dynamic>;
      expect(firstItem['alatId'], 'alat-1');
      expect(firstItem['jumlah'], 2);
    });

    test('copyWith changes selected fields only', () {
      final record = Peminjaman(
        id: 'test-1',
        tanggalKembali: '2026-11-15',
        items: const [
          PeminjamanItem(alatId: 'alat-1', namaAlat: 'Laptop', jumlah: 2),
        ],
      );

      final updated = record.copyWith(
        tanggalKembali: '2026-11-20',
        items: const [
          PeminjamanItem(alatId: 'alat-1', namaAlat: 'Laptop', jumlah: 5),
        ],
      );

      expect(updated.id, record.id);
      expect(updated.tanggalKembali, '2026-11-20');
      expect(updated.items, hasLength(1));
      expect(updated.items.first.namaAlat, 'Laptop');
      expect(updated.items.first.jumlah, 5);
    });
  });
}
