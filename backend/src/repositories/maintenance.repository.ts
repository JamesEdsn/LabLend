
import { prisma } from "../database.js";

export const maintenanceRepository = {
  findAll() {
    return prisma.maintenance.findMany({
      include: {
        alat: true,
        peminjaman: true,
        reportedBy: {
          select: {
            id: true,
            nama: true,
          },
        },
        handledBy: {
          select: {
            id: true,
            nama: true,
          },
        },
      },
      orderBy: {
        tanggalLaporan: "desc",
      },
    });
  },

  start(id: string, adminId: string) {
    return prisma.$transaction(async (tx) => {
      const maintenance = await tx.maintenance.findUnique({
        where: { id },
      });

      if (!maintenance) {
        throw new Error("MAINTENANCE_NOT_FOUND");
      }

      if (maintenance.status !== "REPORTED") {
        throw new Error("INVALID_MAINTENANCE_STATUS");
      }

      const result = await tx.maintenance.updateMany({
        where: {
          id,
          status: "REPORTED",
        },
        data: {
          status: "IN_PROGRESS",
          handledById: adminId,
        },
      });

      if (result.count === 0) {
        throw new Error("INVALID_MAINTENANCE_STATUS");
      }

      await tx.activityLog.create({
        data: {
          userId: adminId,
          action: "START_MAINTENANCE",
          entityType: "MAINTENANCE",
          entityId: id,
          description: `Perbaikan alat ${maintenance.alatId} dimulai`,
        },
      });

      return tx.maintenance.findUnique({
        where: { id },
        include: {
          alat: true,
        },
      });
    });
  },

  complete(
    id: string,
    adminId: string,
    catatanPerbaikan?: string,
  ) {
    return prisma.$transaction(async (tx) => {
      const maintenance = await tx.maintenance.findUnique({
        where: { id },
        include: {
          alat: true,
        },
      });

      if (!maintenance) {
        throw new Error("MAINTENANCE_NOT_FOUND");
      }

      if (maintenance.status !== "IN_PROGRESS") {
        throw new Error("INVALID_MAINTENANCE_STATUS");
      }

      const stockUpdate = await tx.alat.updateMany({
        where: {
          id: maintenance.alatId,
          stokPerawatan: {
            gte: maintenance.jumlah,
          },
        },
        data: {
          stokPerawatan: {
            decrement: maintenance.jumlah,
          },
          stokTersedia: {
            increment: maintenance.jumlah,
          },
        },
      });

      if (stockUpdate.count === 0) {
        throw new Error("INVALID_MAINTENANCE_STOCK");
      }

      const result = await tx.maintenance.updateMany({
        where: {
          id,
          status: "IN_PROGRESS",
        },
        data: {
          status: "COMPLETED",
          handledById: adminId,
          tanggalSelesai: new Date(),
          catatanPerbaikan: catatanPerbaikan?.trim() || null,
        },
      });

      if (result.count === 0) {
        throw new Error("INVALID_MAINTENANCE_STATUS");
      }

      await tx.stockMovement.create({
        data: {
          alatId: maintenance.alatId,
          maintenanceId: id,
          userId: adminId,
          tipe: "MAINTENANCE_COMPLETED",
          jumlah: maintenance.jumlah,
          stokTersediaDelta: maintenance.jumlah,
          stokPerawatanDelta: -maintenance.jumlah,
          keterangan: "Perbaikan alat selesai",
        },
      });

      await tx.activityLog.create({
        data: {
          userId: adminId,
          action: "COMPLETE_MAINTENANCE",
          entityType: "MAINTENANCE",
          entityId: id,
          description: `Perbaikan ${maintenance.alat.nama} selesai. ${maintenance.jumlah} unit dikembalikan ke stok tersedia.`,
        },
      });

      return tx.maintenance.findUnique({
        where: { id },
        include: {
          alat: true,
        },
      });
    });
  },
};
