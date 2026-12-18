
import { Router } from "express";
import { requireAuth } from "../middleware/auth.middleware.js";

export interface MaintenanceRecord {
  id: string;
  alatId: string;
  jumlah: number;
  status: string;
}

export interface MaintenanceRepositoryPort {
  findAll(): Promise<MaintenanceRecord[]>;

  start(
    id: string,
    adminId: string,
  ): Promise<MaintenanceRecord | null>;

  complete(
    id: string,
    adminId: string,
    catatanPerbaikan?: string,
  ): Promise<MaintenanceRecord | null>;
}

export function createMaintenanceRouter(
  repository: MaintenanceRepositoryPort,
): Router {
  const router = Router();

  router.use(requireAuth);

  function requireAslab(
    req: import("express").Request,
    res: import("express").Response,
    next: import("express").NextFunction,
  ) {
    if (req.auth?.role !== "ASLAB") {
      res.status(403).json({
        success: false,
        message: "Hanya ASLAB yang dapat mengelola maintenance",
      });
      return;
    }

    next();
  }

  // GET: daftar maintenance (ASLAB)
  router.get("/", requireAslab, async (_req, res) => {
    try {
      const records = await repository.findAll();

      res.json({
        success: true,
        data: records,
      });
    } catch (error) {
      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal mengambil data maintenance",
      });
    }
  });

  // POST: mulai perbaikan (ASLAB)
  router.post("/:id/start", requireAslab, async (req, res) => {
    try {
      const record = await repository.start(
        String(req.params.id),
        req.auth!.userId,
      );

      res.json({
        success: true,
        message: "Perbaikan berhasil dimulai",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "MAINTENANCE_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Data maintenance tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_MAINTENANCE_STATUS") {
        res.status(409).json({
          success: false,
          message: "Status maintenance tidak valid",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal memulai perbaikan",
      });
    }
  });

  // POST: menyelesaikan perbaikan (ASLAB)
  router.post("/:id/complete", requireAslab, async (req, res) => {
    const catatanPerbaikan = req.body?.catatanPerbaikan;

    if (
      catatanPerbaikan !== undefined &&
      typeof catatanPerbaikan !== "string"
    ) {
      res.status(400).json({
        success: false,
        message: "Catatan perbaikan tidak valid",
      });
      return;
    }

    try {
      const record = await repository.complete(
        String(req.params.id),
        req.auth!.userId,
        catatanPerbaikan,
      );

      res.json({
        success: true,
        message: "Perbaikan selesai dan stok berhasil diperbarui",
        data: record,
      });
    } catch (error) {
      const message = error instanceof Error ? error.message : "";

      if (message === "MAINTENANCE_NOT_FOUND") {
        res.status(404).json({
          success: false,
          message: "Data maintenance tidak ditemukan",
        });
        return;
      }

      if (message === "INVALID_MAINTENANCE_STATUS") {
        res.status(409).json({
          success: false,
          message: "Maintenance belum dalam proses perbaikan",
        });
        return;
      }

      if (message === "INVALID_MAINTENANCE_STOCK") {
        res.status(409).json({
          success: false,
          message: "Stok dalam perawatan tidak mencukupi",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Gagal menyelesaikan perbaikan",
      });
    }
  });

  return router;
}
