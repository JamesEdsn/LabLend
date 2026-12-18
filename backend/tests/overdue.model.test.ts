
import assert from "node:assert/strict";
import test from "node:test";

import { calculateOverdue } from "../src/models/overdue.model.js";

const sekarang = new Date("2026-12-17T10:00:00.000Z");

function makeRecord(
  status: string,
  tanggalKembali: string,
  returnRequestedAt: string | null = null,
  returnedAt: string | null = null,
) {
  return {
    status,
    tanggalKembali: new Date(`${tanggalKembali}T00:00:00.000Z`),
    returnRequestedAt: returnRequestedAt
      ? new Date(returnRequestedAt)
      : null,
    returnedAt: returnedAt ? new Date(returnedAt) : null,
  };
}

test("PENDING tidak dikenakan denda", () => {
  const result = calculateOverdue(
    makeRecord("PENDING", "2026-12-10"),
    sekarang,
  );

  assert.equal(result.denda, 0);
  assert.equal(result.hariTerlambat, 0);
  assert.equal(result.isOverdue, false);
});

test("BORROWED yang belum melewati tanggal kembali tidak dikenakan denda", () => {
  const result = calculateOverdue(
    makeRecord("BORROWED", "2026-12-17"),
    sekarang,
  );

  assert.equal(result.denda, 0);
  assert.equal(result.statusTampilan, "BORROWED");
});

test("BORROWED terlambat tiga hari dikenakan denda Rp15.000", () => {
  const result = calculateOverdue(
    makeRecord("BORROWED", "2026-12-14"),
    sekarang,
  );

  assert.equal(result.hariTerlambat, 3);
  assert.equal(result.dendaPerHari, 5000);
  assert.equal(result.denda, 15000);
  assert.equal(result.isOverdue, true);
  assert.equal(result.statusTampilan, "OVERDUE");
});

test("Denda berhenti dihitung ketika mahasiswa mengajukan pengembalian", () => {
  const result = calculateOverdue(
    makeRecord(
      "RETURN_REQUESTED",
      "2026-12-14",
      "2026-12-16T08:00:00.000Z",
    ),
    sekarang,
  );

  assert.equal(result.hariTerlambat, 2);
  assert.equal(result.denda, 10000);
  assert.equal(result.statusTampilan, "RETURN_REQUESTED");
});

test("RETURNED tetap menggunakan tanggal pengajuan pengembalian untuk menghitung denda", () => {
  const result = calculateOverdue(
    makeRecord(
      "RETURNED",
      "2026-12-14",
      "2026-12-16T08:00:00.000Z",
      "2026-12-17T08:00:00.000Z",
    ),
    sekarang,
  );

  assert.equal(result.hariTerlambat, 2);
  assert.equal(result.denda, 10000);
  assert.equal(result.statusTampilan, "RETURNED");
});
