
import { prisma } from "../database.js";
import type { PeminjamanInput } from "../models/peminjaman.model.js";
import {
  InsufficientStockError,
  InventoryNotFoundError,
} from "../models/stock-error.model.js";
import { calculateOverdue } from "../models/overdue.model.js";

type UserRole = "STUDENT" | "ASLAB";

const peminjamanInclude = {
  details: {
    include: {
      alat: true,
    },
  },
};

export const peminjamanRepository = {
  // STUDENT hanya melihat miliknya; ASLAB melihat semua peminjaman.
  findAll(userId: string, role: UserRole) {
    return prisma.peminjaman
      .findMany({
        where: role === "ASLAB" ? {} : { userId },
        include: peminjamanInclude,
        orderBy: { createdAt: "desc" },
      })
      .then((records) =>
        records.map((record) => calculateOverdue(record)),
      );
  },

  // STUDENT hanya bisa membatalkan pengajuan miliknya.
  // Peminjaman PENDING dan APPROVED dapat dibatalkan.
  cancel(id: string, userId: string) {
    return prisma.$transaction(async (tx) => {
      const peminjaman = await tx.peminjaman.findFirst({
        where: {
          id,
          userId,
        },
        include: {
          details: true,
        },
      });

      if (!peminjaman) {
        throw new Error("PEMINJAMAN_NOT_FOUND");
      }

      if (
        peminjaman.status !== "PENDING" &&
        peminjaman.status !== "APPROVED"
      ) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      const updated = await tx.peminjaman.updateMany({
        where: {
          id,
          userId,
          status: peminjaman.status,
        },
        data: {
          status: "CANCELLED",
        },
      });

      if (updated.count === 0) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      // Jika sudah disetujui, lepaskan stok yang sebelumnya dipesan.
      if (peminjaman.status === "APPROVED") {
        for (const detail of peminjaman.details) {
          const stockUpdate = await tx.alat.updateMany({
            where: {
              id: detail.alatId,
              stokDipesan: {
                gte: detail.jumlah,
              },
            },
            data: {
              stokDipesan: {
                decrement: detail.jumlah,
              },
              stokTersedia: {
                increment: detail.jumlah,
              },
            },
          });

          if (stockUpdate.count === 0) {
            throw new Error("INVALID_RESERVED_STOCK");
          }

          await tx.stockMovement.create({
            data: {
              alatId: detail.alatId,
              peminjamanId: id,
              userId,
              tipe: "RESERVATION_RELEASE",
              jumlah: detail.jumlah,
              stokDipesanDelta: -detail.jumlah,
              stokTersediaDelta: detail.jumlah,
              keterangan:
                "Stok pesanan dikembalikan karena peminjaman dibatalkan",
            },
          });
        }
      }

      await tx.activityLog.create({
        data: {
          userId,
          action: "CANCEL",
          entityType: "PEMINJAMAN",
          entityId: id,
          description: "Mahasiswa membatalkan pengajuan peminjaman",
        },
      });

      return tx.peminjaman.findUnique({
        where: { id },
        include: peminjamanInclude,
      });
    });
  },

  // STUDENT hanya bisa membuka detail miliknya; ASLAB bisa membuka semuanya.
  findById(id: string, userId: string, role: UserRole) {
    return prisma.peminjaman
      .findFirst({
        where: {
          id,
          ...(role === "STUDENT" ? { userId } : {}),
        },
        include: peminjamanInclude,
      })
      .then((record) =>
        record ? calculateOverdue(record) : null,
      );
  },

  // STUDENT membuat pengajuan peminjaman.
  create(data: PeminjamanInput, userId: string) {
    return prisma.$transaction(async (tx) => {
      for (const item of data.items) {
        const alat = await tx.alat.findUnique({
          where: { id: item.alatId },
        });

        if (!alat || !alat.isActive) {
          throw new InventoryNotFoundError();
        }

        if (alat.stokTersedia < item.jumlah) {
          throw new InsufficientStockError(
            alat.stokTersedia,
            item.jumlah,
          );
        }
      }

      return tx.peminjaman.create({
        data: {
          userId,
          tanggalKembali: new Date(
            `${data.tanggalKembali}T00:00:00.000Z`,
          ),
          status: "PENDING",
          details: {
            create: data.items.map((item) => ({
              alatId: item.alatId,
              jumlah: item.jumlah,
            })),
          },
        },
        include: peminjamanInclude,
      });
    });
  },

  // ASLAB menyetujui peminjaman dan memesan stok.
  approve(id: string, adminId: string) {
    return prisma.$transaction(async (tx) => {
      const peminjaman = await tx.peminjaman.findUnique({
        where: { id },
        include: { details: true },
      });

      if (!peminjaman) {
        throw new Error("PEMINJAMAN_NOT_FOUND");
      }

      if (peminjaman.status !== "PENDING") {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      const updated = await tx.peminjaman.updateMany({
        where: { id, status: "PENDING" },
        data: {
          status: "APPROVED",
          approvedById: adminId,
          approvedAt: new Date(),
        },
      });

      if (updated.count === 0) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      for (const detail of peminjaman.details) {
        const stockUpdate = await tx.alat.updateMany({
          where: {
            id: detail.alatId,
            isActive: true,
            stokTersedia: { gte: detail.jumlah },
          },
          data: {
            stokTersedia: { decrement: detail.jumlah },
            stokDipesan: { increment: detail.jumlah },
          },
        });

        if (stockUpdate.count === 0) {
          throw new Error("INSUFFICIENT_STOCK");
        }

        await tx.stockMovement.create({
          data: {
            alatId: detail.alatId,
            peminjamanId: id,
            userId: adminId,
            tipe: "RESERVATION",
            jumlah: detail.jumlah,
            stokTersediaDelta: -detail.jumlah,
            stokDipesanDelta: detail.jumlah,
            keterangan: "Stok dipesan setelah peminjaman disetujui",
          },
        });
      }

      await tx.activityLog.create({
        data: {
          userId: adminId,
          action: "APPROVE",
          entityType: "PEMINJAMAN",
          entityId: id,
          description: "Pengajuan peminjaman disetujui",
        },
      });

      return tx.peminjaman.findUnique({
        where: { id },
        include: peminjamanInclude,
      });
    });
  },

  // ASLAB menolak pengajuan peminjaman.
  reject(id: string, adminId: string, reason: string) {
    return prisma.$transaction(async (tx) => {
      const peminjaman = await tx.peminjaman.findUnique({
        where: { id },
      });

      if (!peminjaman) {
        throw new Error("PEMINJAMAN_NOT_FOUND");
      }

      if (peminjaman.status !== "PENDING") {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      const updated = await tx.peminjaman.updateMany({
        where: { id, status: "PENDING" },
        data: {
          status: "REJECTED",
          approvedById: adminId,
          approvedAt: new Date(),
          rejectionReason: reason,
        },
      });

      if (updated.count === 0) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      await tx.activityLog.create({
        data: {
          userId: adminId,
          action: "REJECT",
          entityType: "PEMINJAMAN",
          entityId: id,
          description: `Pengajuan ditolak: ${reason}`,
        },
      });

      return tx.peminjaman.findUnique({
        where: { id },
        include: peminjamanInclude,
      });
    });
  },

  // ASLAB menyerahkan barang kepada mahasiswa.
  handover(id: string, adminId: string) {
    return prisma.$transaction(async (tx) => {
      const peminjaman = await tx.peminjaman.findUnique({
        where: { id },
        include: { details: true },
      });

      if (!peminjaman) {
        throw new Error("PEMINJAMAN_NOT_FOUND");
      }

      if (peminjaman.status !== "APPROVED") {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      const updated = await tx.peminjaman.updateMany({
        where: { id, status: "APPROVED" },
        data: {
          status: "BORROWED",
          handedOverById: adminId,
          handedOverAt: new Date(),
        },
      });

      if (updated.count === 0) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      for (const detail of peminjaman.details) {
        const stockUpdate = await tx.alat.updateMany({
          where: {
            id: detail.alatId,
            stokDipesan: { gte: detail.jumlah },
          },
          data: {
            stokDipesan: { decrement: detail.jumlah },
            stokDipinjam: { increment: detail.jumlah },
          },
        });

        if (stockUpdate.count === 0) {
          throw new Error("INVALID_RESERVED_STOCK");
        }

        await tx.stockMovement.create({
          data: {
            alatId: detail.alatId,
            peminjamanId: id,
            userId: adminId,
            tipe: "HANDOVER",
            jumlah: detail.jumlah,
            stokDipesanDelta: -detail.jumlah,
            stokDipinjamDelta: detail.jumlah,
            keterangan: "Barang diserahkan kepada mahasiswa",
          },
        });
      }

      await tx.activityLog.create({
        data: {
          userId: adminId,
          action: "HANDOVER",
          entityType: "PEMINJAMAN",
          entityId: id,
          description: "Barang berhasil diserahkan kepada mahasiswa",
        },
      });

      return tx.peminjaman.findUnique({
        where: { id },
        include: peminjamanInclude,
      });
    });
  },

  // Mahasiswa mengajukan pengembalian barang.
  requestReturn(id: string, userId: string) {
    return prisma.$transaction(async (tx) => {
      const peminjaman = await tx.peminjaman.findFirst({
        where: {
          id,
          userId,
        },
      });

      if (!peminjaman) {
        throw new Error("PEMINJAMAN_NOT_FOUND");
      }

      if (peminjaman.status !== "BORROWED") {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      const updated = await tx.peminjaman.updateMany({
        where: {
          id,
          userId,
          status: "BORROWED",
        },
        data: {
          status: "RETURN_REQUESTED",
          returnRequestedAt: new Date(),
        },
      });

      if (updated.count === 0) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      await tx.activityLog.create({
        data: {
          userId,
          action: "REQUEST_RETURN",
          entityType: "PEMINJAMAN",
          entityId: id,
          description: "Mahasiswa mengajukan pengembalian barang",
        },
      });

      return tx.peminjaman.findUnique({
        where: { id },
        include: peminjamanInclude,
      });
    });
  },

  // ASLAB memeriksa kondisi barang yang dikembalikan.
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
  ) {
    return prisma.$transaction(async (tx) => {
      const peminjaman = await tx.peminjaman.findUnique({
        where: { id },
        include: { details: true },
      });

      if (!peminjaman) {
        throw new Error("PEMINJAMAN_NOT_FOUND");
      }

      if (peminjaman.status !== "RETURN_REQUESTED") {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      if (data.items.length !== peminjaman.details.length) {
        throw new Error("INVALID_RETURN_DETAILS");
      }

      for (const detail of peminjaman.details) {
        const item = data.items.find(
          (entry) => entry.alatId === detail.alatId,
        );

        if (!item) {
          throw new Error("INVALID_RETURN_DETAILS");
        }

        if (
          !Number.isInteger(item.jumlahBaik) ||
          !Number.isInteger(item.jumlahRusak) ||
          item.jumlahBaik < 0 ||
          item.jumlahRusak < 0 ||
          item.jumlahBaik + item.jumlahRusak !== detail.jumlah
        ) {
          throw new Error("INVALID_RETURN_DETAILS");
        }

        if (
          item.jumlahRusak > 0 &&
          (!item.deskripsiKerusakan ||
            item.deskripsiKerusakan.trim().length === 0)
        ) {
          throw new Error("DAMAGE_DESCRIPTION_REQUIRED");
        }
      }

      const updated = await tx.peminjaman.updateMany({
        where: {
          id,
          status: "RETURN_REQUESTED",
        },
        data: {
          status: "RETURNED",
          returnedById: adminId,
          returnedAt: new Date(),
          catatanPengembalian:
            data.catatanPengembalian?.trim() || null,
        },
      });

      if (updated.count === 0) {
        throw new Error("INVALID_PEMINJAMAN_STATUS");
      }

      for (const detail of peminjaman.details) {
        const item = data.items.find(
          (entry) => entry.alatId === detail.alatId,
        )!;

        const jumlahBaik = item.jumlahBaik;
        const jumlahRusak = item.jumlahRusak;

        const stockUpdate = await tx.alat.updateMany({
          where: {
            id: detail.alatId,
            stokDipinjam: {
              gte: detail.jumlah,
            },
          },
          data: {
            stokDipinjam: {
              decrement: detail.jumlah,
            },
            stokTersedia: {
              increment: jumlahBaik,
            },
            stokPerawatan: {
              increment: jumlahRusak,
            },
          },
        });

        if (stockUpdate.count === 0) {
          throw new Error("INVALID_BORROWED_STOCK");
        }

        await tx.detailPeminjaman.update({
          where: {
            id: detail.id,
          },
          data: {
            jumlahDikembalikan: detail.jumlah,
            jumlahRusak,
          },
        });

        if (jumlahBaik > 0) {
          await tx.stockMovement.create({
            data: {
              alatId: detail.alatId,
              peminjamanId: id,
              userId: adminId,
              tipe: "RETURN_GOOD",
              jumlah: jumlahBaik,
              stokDipinjamDelta: -jumlahBaik,
              stokTersediaDelta: jumlahBaik,
              keterangan: "Barang dikembalikan dalam kondisi baik",
            },
          });
        }

        if (jumlahRusak > 0) {
          const maintenance = await tx.maintenance.create({
            data: {
              alatId: detail.alatId,
              peminjamanId: id,
              reportedById: adminId,
              jumlah: jumlahRusak,
              deskripsiKerusakan:
                item.deskripsiKerusakan!.trim(),
              status: "REPORTED",
            },
          });

          await tx.stockMovement.create({
            data: {
              alatId: detail.alatId,
              peminjamanId: id,
              maintenanceId: maintenance.id,
              userId: adminId,
              tipe: "RETURN_DAMAGED",
              jumlah: jumlahRusak,
              stokDipinjamDelta: -jumlahRusak,
              stokPerawatanDelta: jumlahRusak,
              keterangan:
                "Barang rusak dikembalikan dan masuk perawatan",
            },
          });
        }
      }

      await tx.activityLog.create({
        data: {
          userId: adminId,
          action: "INSPECT_RETURN",
          entityType: "PEMINJAMAN",
          entityId: id,
          description: "ASLAB menyelesaikan pemeriksaan pengembalian",
        },
      });

      return tx.peminjaman.findUnique({
        where: { id },
        include: peminjamanInclude,
      });
    });
  },
};
