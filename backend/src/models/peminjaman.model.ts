
export interface PeminjamanItemInput {
  alatId: string;
  jumlah: number;
}

export interface PeminjamanInput {
  tanggalKembali: string;
  items: PeminjamanItemInput[];
}

export function isValidPeminjaman(
  data: unknown,
): data is PeminjamanInput {
  if (typeof data !== "object" || data === null) {
    return false;
  }

  const item = data as Record<string, unknown>;

  if (
    typeof item.tanggalKembali !== "string" ||
    !/^\d{4}-\d{2}-\d{2}$/.test(item.tanggalKembali)
  ) {
    return false;
  }

  const date = new Date(`${item.tanggalKembali}T00:00:00.000Z`);

  if (
    Number.isNaN(date.getTime()) ||
    date.toISOString().slice(0, 10) !== item.tanggalKembali
  ) {
    return false;
  }

  if (!Array.isArray(item.items) || item.items.length === 0) {
    return false;
  }

  const alatIds = new Set<string>();

  for (const detail of item.items) {
    if (
      typeof detail !== "object" ||
      detail === null
    ) {
      return false;
    }

    const alat = detail as Record<string, unknown>;

    if (
      typeof alat.alatId !== "string" ||
      alat.alatId.trim().length === 0 ||
      typeof alat.jumlah !== "number" ||
      !Number.isInteger(alat.jumlah) ||
      alat.jumlah <= 0
    ) {
      return false;
    }

    if (alatIds.has(alat.alatId)) {
      return false;
    }

    alatIds.add(alat.alatId);
  }

  return true;
}
