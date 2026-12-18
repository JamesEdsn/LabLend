
const DENDA_PER_HARI = 5000;

interface OverdueInput {
  status: string;
  tanggalKembali: Date;
  returnRequestedAt: Date | null;
  returnedAt: Date | null;
}

export function calculateOverdue<T extends OverdueInput>(
  record: T,
  sekarang: Date = new Date(),
) {
  const statusBisaDihitung = [
    "BORROWED",
    "RETURN_REQUESTED",
    "RETURNED",
  ];

  if (!statusBisaDihitung.includes(record.status)) {
    return {
      ...record,
      statusTampilan: record.status,
      isOverdue: false,
      hariTerlambat: 0,
      dendaPerHari: DENDA_PER_HARI,
      denda: 0,
    };
  }

  // Denda berhenti dihitung ketika mahasiswa mengajukan pengembalian.
  const tanggalAkhir =
    record.returnRequestedAt ??
    record.returnedAt ??
    sekarang;

  const tanggalJatuhTempo = Date.UTC(
    record.tanggalKembali.getUTCFullYear(),
    record.tanggalKembali.getUTCMonth(),
    record.tanggalKembali.getUTCDate(),
  );

  const tanggalPerhitungan = Date.UTC(
    tanggalAkhir.getUTCFullYear(),
    tanggalAkhir.getUTCMonth(),
    tanggalAkhir.getUTCDate(),
  );

  const selisihHari = Math.floor(
    (tanggalPerhitungan - tanggalJatuhTempo) /
      (1000 * 60 * 60 * 24),
  );

  const hariTerlambat = Math.max(0, selisihHari);
  const isOverdue = hariTerlambat > 0;

  return {
    ...record,
    statusTampilan:
      record.status === "BORROWED" && isOverdue
        ? "OVERDUE"
        : record.status,
    isOverdue,
    hariTerlambat,
    dendaPerHari: DENDA_PER_HARI,
    denda: hariTerlambat * DENDA_PER_HARI,
  };
}
