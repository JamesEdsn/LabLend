
import { Router } from "express";

import {
  isValidPeminjaman,
  type PeminjamanInput,
} from "../models/peminjaman.model.js";

import { requireAuth } from "../middleware/auth.middleware.js";

import {
  InsufficientStockError,
  InventoryNotFoundError,
} from "../models/stock-error.model.js";

export interface PeminjamanRecord {
  id: string;
  userId: string | null;
}

type UserRole = "STUDENT" | "ASLAB";

export interface PeminjamanRepositoryPort {
  findAll(
    userId: string,
    role: UserRole,
  ): Promise<PeminjamanRecord[]>;

  findById(
    id: string,
    userId: string,
    role: UserRole,
  ): Promise<PeminjamanRecord | null>;

  create(
    data: PeminjamanInput,
    userId: string,
  ): Promise<PeminjamanRecord>;

  approve(
    id: string,
    adminId: string,
  ): Promise<PeminjamanRecord | null>;

  reject(
    id: string,
    adminId: string,
    reason: string,
  ): Promise<PeminjamanRecord | null>;

  handover(
    id: string,
    adminId: string,
  ): Promise<PeminjamanRecord | null>;

  requestReturn(
    id: string,
    userId: string,
  ): Promise<PeminjamanRecord | null>;

  cancel(
    id: string,
    userId: string,
  ): Promise<PeminjamanRecord | null>;

  inspectReturn(
    id: string,
    adminId: string,
    data: {
      items: {
        alatId: string;
        jumlahBaik: number;
        jumlahRusak: number;
        deskripsiKerusakan?: string;
      }[];
      catatanPengembalian?: string;
    },
  ): Promise<PeminjamanRecord | null>;
}

export function createPeminjamanRouter(
  repository: PeminjamanRepositoryPort,
): Router {
  const router = Router();

  router.use(requireAuth);

  // GET: daftar peminjaman
  // STUDENT hanya melihat miliknya, ASLAB melihat semua.
  router.get("/", async (req, res) => {
    try {
      const records = await repository.findAll(
        req.auth!.userId,
        req.auth!.role,
      );

      res.json({
        success: true,
        data: records,
      });
    } catch (error) {
      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data peminjaman",
      });
    }
  });

  // GET: detail peminjaman
  // STUDENT hanya melihat detail miliknya, ASLAB bisa melihat semuanya.
  router.get("/:id", async (req, res) => {
    try {
      const record = await repository.findById(
        req.params.id,
        req.auth!.userId,
        req.auth!.role,
      );

      if (!record) {
        res.status(404).json({
          success: false,
          message: "Data peminjaman tidak ditemukan",
        });
        return;
      }

      res.json({
        success: true,
        data: record,
      });
    } catch (error) {
      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil detail peminjaman",
      });
    }
  });

  // POST: membuat pengajuan peminjaman
  router.post("/", async (req, res) => {
    if (!isValidPeminjaman(req.body)) {
      res.status(400).json({
        success: false,
        message: "Data peminjaman tidak valid",
      });
      return;
    }

    try {
      const record = await repository.create(
        req.body,
        req.auth!.userId,
      );

      res.status(201).json({
        success: true,
        message: "Pengajuan peminjaman berhasil dibuat",
        data: record,
      });
    } catch (error) {
      if (error instanceof InsufficientStockError) {
        res.status(409).json({
          success: false,
          message: error.message,
        });
        return;
      }

      if (error instanceof InventoryNotFoundError) {
        res.status(404).json({
          success: false,
          message: error.message,
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal membuat pengajuan peminjaman",
      });
    }
  });

  // POST: menyetujui peminjaman (ASLAB)
  router.post("/:id/approve", async (req, res) => {
    if (req.auth!.role !== "ASLAB") {
      res.status(403).json({
        success: false,
        message: "Hanya ASLAB yang dapat menyetujui peminjaman",
      });
      return;
    }

    try {
      const record = await repository.approve(
        req.params.id,
        req.auth!.userId,
      );

      res.json({
        success: true,
        message: "Pengajuan peminjaman berhasil disetujui",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "PEMINJAMAN_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Peminjaman tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_PEMINJAMAN_STATUS") {
        res.status(409).json({
          success: false,
          message: "Status peminjaman tidak valid",
        });
        return;
      }

      if (message === "INSUFFICIENT_STOCK") {
        res.status(409).json({
          success: false,
          message: "Stok tersedia tidak mencukupi",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal menyetujui peminjaman",
      });
    }
  });

  // POST: menolak peminjaman (ASLAB)
  router.post("/:id/reject", async (req, res) => {
    if (req.auth!.role !== "ASLAB") {
      res.status(403).json({
        success: false,
        message: "Hanya ASLAB yang dapat menolak peminjaman",
      });
      return;
    }

    const reason = req.body?.reason;

    if (typeof reason !== "string" || reason.trim().length === 0) {
      res.status(400).json({
        success: false,
        message: "Alasan penolakan wajib diisi",
      });
      return;
    }

    try {
      const record = await repository.reject(
        req.params.id,
        req.auth!.userId,
        reason.trim(),
      );

      res.json({
        success: true,
        message: "Pengajuan peminjaman berhasil ditolak",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "PEMINJAMAN_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Peminjaman tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_PEMINJAMAN_STATUS") {
        res.status(409).json({
          success: false,
          message: "Status peminjaman tidak valid",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal menolak peminjaman",
      });
    }
  });

  // POST: serah terima barang (ASLAB)
  router.post("/:id/handover", async (req, res) => {
    if (req.auth!.role !== "ASLAB") {
      res.status(403).json({
        success: false,
        message: "Hanya ASLAB yang dapat melakukan serah terima",
      });
      return;
    }

    try {
      const record = await repository.handover(
        req.params.id,
        req.auth!.userId,
      );

      res.json({
        success: true,
        message: "Barang berhasil diserahkan kepada mahasiswa",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "PEMINJAMAN_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Peminjaman tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_PEMINJAMAN_STATUS") {
        res.status(409).json({
          success: false,
          message: "Status peminjaman tidak valid",
        });
        return;
      }

      if (message === "INVALID_RESERVED_STOCK") {
        res.status(409).json({
          success: false,
          message: "Stok yang dipesan tidak mencukupi",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal melakukan serah terima barang",
      });
    }
  });

  // POST: mahasiswa mengajukan pengembalian
  router.post("/:id/return-request", async (req, res) => {
    if (req.auth!.role !== "STUDENT") {
      res.status(403).json({
        success: false,
        message: "Hanya mahasiswa yang dapat mengajukan pengembalian",
      });
      return;
    }

    try {
      const record = await repository.requestReturn(
        req.params.id,
        req.auth!.userId,
      );

      res.status(200).json({
        success: true,
        message: "Pengajuan pengembalian berhasil",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "PEMINJAMAN_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Data peminjaman tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_PEMINJAMAN_STATUS") {
        res.status(409).json({
          success: false,
          message: "Status peminjaman tidak memungkinkan pengembalian",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal mengajukan pengembalian",
      });
    }
  });

  // POST: mahasiswa membatalkan peminjaman
  router.post("/:id/cancel", async (req, res) => {
    if (req.auth!.role !== "STUDENT") {
      res.status(403).json({
        success: false,
        message: "Hanya mahasiswa yang dapat membatalkan peminjaman",
      });
      return;
    }

    try {
      const record = await repository.cancel(
        req.params.id,
        req.auth!.userId,
      );

      res.status(200).json({
        success: true,
        message: "Peminjaman berhasil dibatalkan",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "PEMINJAMAN_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Data peminjaman tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_PEMINJAMAN_STATUS") {
        res.status(409).json({
          success: false,
          message: "Peminjaman tidak dapat dibatalkan pada status ini",
        });
        return;
      }

      if (message === "INVALID_RESERVED_STOCK") {
        res.status(409).json({
          success: false,
          message: "Stok yang dipesan tidak mencukupi untuk pembatalan",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal membatalkan peminjaman",
      });
    }
  });

  // POST: pemeriksaan pengembalian barang (ASLAB)
  router.post("/:id/inspect-return", async (req, res) => {
    if (req.auth!.role !== "ASLAB") {
      res.status(403).json({
        success: false,
        message: "Hanya ASLAB yang dapat memeriksa pengembalian",
      });
      return;
    }

    const { items, catatanPengembalian } = req.body ?? {};

    if (
      !Array.isArray(items) ||
      items.length === 0 ||
      (catatanPengembalian !== undefined &&
        typeof catatanPengembalian !== "string")
    ) {
      res.status(400).json({
        success: false,
        message: "Data pemeriksaan pengembalian tidak valid",
      });
      return;
    }

    const alatIds = new Set<string>();

    for (const item of items) {
      if (
        typeof item?.alatId !== "string" ||
        item.alatId.trim().length === 0 ||
        !Number.isInteger(item.jumlahBaik) ||
        !Number.isInteger(item.jumlahRusak) ||
        item.jumlahBaik < 0 ||
        item.jumlahRusak < 0 ||
        (item.deskripsiKerusakan !== undefined &&
          typeof item.deskripsiKerusakan !== "string")
      ) {
        res.status(400).json({
          success: false,
          message: "Detail pemeriksaan barang tidak valid",
        });
        return;
      }

      if (alatIds.has(item.alatId)) {
        res.status(400).json({
          success: false,
          message: "Alat tidak boleh dimasukkan lebih dari sekali",
        });
        return;
      }

      alatIds.add(item.alatId);

      if (
        item.jumlahRusak > 0 &&
        (!item.deskripsiKerusakan ||
          item.deskripsiKerusakan.trim().length === 0)
      ) {
        res.status(400).json({
          success: false,
          message: "Deskripsi kerusakan wajib diisi",
        });
        return;
      }
    }

    try {
      const record = await repository.inspectReturn(
        req.params.id,
        req.auth!.userId,
        {
          items,
          catatanPengembalian,
        },
      );

      res.status(200).json({
        success: true,
        message: "Pemeriksaan pengembalian berhasil",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "PEMINJAMAN_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Peminjaman tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_PEMINJAMAN_STATUS") {
        res.status(409).json({
          success: false,
          message: "Peminjaman belum mengajukan pengembalian",
        });
        return;
      }

      if (message === "INVALID_RETURN_DETAILS") {
        res.status(400).json({
          success: false,
          message: "Jumlah barang yang diperiksa tidak sesuai",
        });
        return;
      }

      if (message === "DAMAGE_DESCRIPTION_REQUIRED") {
        res.status(400).json({
          success: false,
          message: "Deskripsi kerusakan wajib diisi",
        });
        return;
      }

      if (message === "INVALID_BORROWED_STOCK") {
        res.status(409).json({
          success: false,
          message: "Stok barang yang dipinjam tidak mencukupi",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal memeriksa pengembalian barang",
      });
    }
  });

  return router;
}
