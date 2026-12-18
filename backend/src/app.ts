
import express from "express";
import cors from "cors";

import authRouter from "./routes/auth.routes.js";

import {
  createPeminjamanRouter,
  type PeminjamanRepositoryPort,
} from "./routes/peminjaman.routes.js";

import {
  createAlatRouter,
  type AlatRepositoryPort,
} from "./routes/alat.routes.js";

import {
  createMaintenanceRouter,
  type MaintenanceRepositoryPort,
} from "./routes/maintenance.routes.js";

export function createApp(
  repository: PeminjamanRepositoryPort,
  alatRepository?: AlatRepositoryPort,
  maintenanceRepository?: MaintenanceRepositoryPort,
) {
  const app = express();

  app.use(cors());
  app.use(express.json());

  app.get("/", (_req, res) => {
    res.json({
      success: true,
      message: "LabLend API is running",
    });
  });

  app.use("/api/auth", authRouter);

  app.use("/api/peminjaman", createPeminjamanRouter(repository));

  if (alatRepository) {
    app.use("/api/alat", createAlatRouter(alatRepository));
  }

  if (maintenanceRepository) {
    app.use(
      "/api/maintenance",
      createMaintenanceRouter(maintenanceRepository),
    );
  }

  app.use(
    (
      error: unknown,
      _req: express.Request,
      res: express.Response,
      _next: express.NextFunction,
    ) => {
      if (
        typeof error === "object" &&
        error !== null &&
        "type" in error &&
        error.type === "entity.parse.failed"
      ) {
        res.status(400).json({
          success: false,
          message: "Format JSON tidak valid",
        });
        return;
      }

      console.error(error);
      res.status(500).json({
        success: false,
        message: "Terjadi kesalahan pada server",
      });
    },
  );

  return app;
}
