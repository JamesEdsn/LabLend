
import "dotenv/config";
import { createApp } from "./app.js";
import { prisma } from "./database.js";

import { peminjamanRepository } from "./repositories/peminjaman.repository.js";
import { alatRepository } from "./repositories/alat.repository.js";
import { maintenanceRepository } from "./repositories/maintenance.repository.js";

const PORT = Number(process.env.PORT || 3000);
const HOST = "0.0.0.0";

const app = createApp(
  peminjamanRepository,
  alatRepository,
  maintenanceRepository,
);

const server = app.listen(PORT, HOST, () => {
  console.log(`LabLend API berjalan di http://${HOST}:${PORT}`);
});

async function shutdown() {
  console.log("Menutup LabLend API...");

  server.close(async () => {
    await prisma.$disconnect();
    process.exit(0);
  });
}

process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
