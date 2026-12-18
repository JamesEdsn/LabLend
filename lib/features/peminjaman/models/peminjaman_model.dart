class PeminjamanItem {
  final String alatId;
  final String namaAlat;
  final int jumlah;

  const PeminjamanItem({
    required this.alatId,
    required this.namaAlat,
    required this.jumlah,
  });

  factory PeminjamanItem.fromJson(Map<String, dynamic> json) {
    final alat = json['alat'];

    return PeminjamanItem(
      alatId: (json['alatId'] ?? (alat is Map ? alat['id'] : null) ?? '')
          .toString(),
      namaAlat:
          (alat is Map
                  ? alat['nama']
                  : json['namaAlat'] ?? json['nama'] ?? 'Alat')
              .toString(),
      jumlah: (json['jumlah'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'alatId': alatId, 'jumlah': jumlah};
  }
}

class Peminjaman {
  final String id;
  final String tanggalKembali;
  final String status;
  final List<PeminjamanItem> items;
  final String? createdAt;
  final String? statusTampilan;
  final bool isOverdue;
  final int hariTerlambat;
  final int dendaPerHari;
  final int denda;

  // Kompatibilitas dengan beberapa tampilan lama.
  final String alat;
  final int jumlah;

  Peminjaman({
    required this.id,
    required this.tanggalKembali,
    this.status = 'PENDING',
    this.items = const [],
    this.createdAt,
    this.statusTampilan,
    this.isOverdue = false,
    this.hariTerlambat = 0,
    this.dendaPerHari = 5000,
    this.denda = 0,
    String? alat,
    int? jumlah,
  }) : alat =
           alat ??
           (items.isEmpty
               ? '-'
               : items.map((item) => item.namaAlat).join(', ')),
       jumlah =
           jumlah ?? items.fold<int>(0, (total, item) => total + item.jumlah);

  factory Peminjaman.fromJson(Map<String, dynamic> json) {
    final rawItems = json['details'] ?? json['items'];
    final parsedItems = <PeminjamanItem>[];

    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          parsedItems.add(PeminjamanItem.fromJson(item));
        } else if (item is Map) {
          parsedItems.add(
            PeminjamanItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawDate = json['tanggalKembali']?.toString() ?? '';

    return Peminjaman(
      id: json['id']?.toString() ?? '',
      tanggalKembali: rawDate.contains('T')
          ? rawDate.split('T').first
          : rawDate,
      status: json['status']?.toString() ?? 'PENDING',
      items: parsedItems,
      createdAt: json['createdAt']?.toString(),
      statusTampilan: json['statusTampilan']?.toString(),
      isOverdue: json['isOverdue'] == true,
      hariTerlambat: (json['hariTerlambat'] as num?)?.toInt() ?? 0,
      dendaPerHari: (json['dendaPerHari'] as num?)?.toInt() ?? 5000,
      denda: (json['denda'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tanggalKembali': tanggalKembali,
      'status': status,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }

  Peminjaman copyWith({
    String? id,
    String? tanggalKembali,
    String? status,
    List<PeminjamanItem>? items,
    String? statusTampilan,
    bool? isOverdue,
    int? hariTerlambat,
    int? denda,
  }) {
    return Peminjaman(
      id: id ?? this.id,
      tanggalKembali: tanggalKembali ?? this.tanggalKembali,
      status: status ?? this.status,
      items: items ?? this.items,
      statusTampilan: statusTampilan ?? this.statusTampilan,
      isOverdue: isOverdue ?? this.isOverdue,
      hariTerlambat: hariTerlambat ?? this.hariTerlambat,
      dendaPerHari: dendaPerHari,
      denda: denda ?? this.denda,
      createdAt: createdAt,
    );
  }
}
