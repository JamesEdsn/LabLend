-- Hapus seluruh data peminjaman lama karena hanya merupakan data testing.
DELETE FROM `peminjaman`;

/*
  Warnings:

  - You are about to drop the column `alat` on the `peminjaman` table. All the data in the column will be lost.
  - You are about to drop the column `alatId` on the `peminjaman` table. All the data in the column will be lost.
  - You are about to drop the column `jumlah` on the `peminjaman` table. All the data in the column will be lost.
  - You are about to alter the column `tanggalKembali` on the `peminjaman` table. The data in that column could be lost. The data in that column will be cast from `VarChar(191)` to `Date`.

*/
-- DropForeignKey
ALTER TABLE `peminjaman` DROP FOREIGN KEY `peminjaman_alatId_fkey`;

-- DropIndex
DROP INDEX `peminjaman_alatId_idx` ON `peminjaman`;

-- AlterTable
ALTER TABLE `alat` ADD COLUMN `isActive` BOOLEAN NOT NULL DEFAULT true,
    ADD COLUMN `stokDipesan` INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN `stokDipinjam` INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN `stokMinimal` INTEGER NOT NULL DEFAULT 1,
    ADD COLUMN `stokPerawatan` INTEGER NOT NULL DEFAULT 0;

-- AlterTable
ALTER TABLE `peminjaman` DROP COLUMN `alat`,
    DROP COLUMN `alatId`,
    DROP COLUMN `jumlah`,
    ADD COLUMN `approvedAt` DATETIME(3) NULL,
    ADD COLUMN `approvedById` VARCHAR(191) NULL,
    ADD COLUMN `catatanPengembalian` TEXT NULL,
    ADD COLUMN `handedOverAt` DATETIME(3) NULL,
    ADD COLUMN `handedOverById` VARCHAR(191) NULL,
    ADD COLUMN `rejectionReason` TEXT NULL,
    ADD COLUMN `returnRequestedAt` DATETIME(3) NULL,
    ADD COLUMN `returnedAt` DATETIME(3) NULL,
    ADD COLUMN `returnedById` VARCHAR(191) NULL,
    ADD COLUMN `status` ENUM('PENDING', 'APPROVED', 'REJECTED', 'BORROWED', 'RETURN_REQUESTED', 'RETURNED', 'CANCELLED') NOT NULL DEFAULT 'PENDING',
    ADD COLUMN `tanggalPengajuan` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    MODIFY `tanggalKembali` DATE NOT NULL;

-- AlterTable
ALTER TABLE `users` ADD COLUMN `isActive` BOOLEAN NOT NULL DEFAULT true;

-- CreateTable
CREATE TABLE `detail_peminjaman` (
    `id` VARCHAR(191) NOT NULL,
    `peminjamanId` VARCHAR(191) NOT NULL,
    `alatId` VARCHAR(191) NOT NULL,
    `jumlah` INTEGER NOT NULL,
    `jumlahDikembalikan` INTEGER NOT NULL DEFAULT 0,
    `jumlahRusak` INTEGER NOT NULL DEFAULT 0,
    `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updatedAt` DATETIME(3) NOT NULL,

    INDEX `detail_peminjaman_alatId_idx`(`alatId`),
    UNIQUE INDEX `detail_peminjaman_peminjamanId_alatId_key`(`peminjamanId`, `alatId`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `maintenance` (
    `id` VARCHAR(191) NOT NULL,
    `alatId` VARCHAR(191) NOT NULL,
    `peminjamanId` VARCHAR(191) NULL,
    `reportedById` VARCHAR(191) NOT NULL,
    `handledById` VARCHAR(191) NULL,
    `jumlah` INTEGER NOT NULL,
    `deskripsiKerusakan` TEXT NOT NULL,
    `status` ENUM('REPORTED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED') NOT NULL DEFAULT 'REPORTED',
    `tanggalLaporan` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `tanggalSelesai` DATETIME(3) NULL,
    `catatanPerbaikan` TEXT NULL,
    `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `updatedAt` DATETIME(3) NOT NULL,

    INDEX `maintenance_alatId_idx`(`alatId`),
    INDEX `maintenance_status_idx`(`status`),
    INDEX `maintenance_peminjamanId_idx`(`peminjamanId`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `stock_movements` (
    `id` VARCHAR(191) NOT NULL,
    `alatId` VARCHAR(191) NOT NULL,
    `peminjamanId` VARCHAR(191) NULL,
    `maintenanceId` VARCHAR(191) NULL,
    `userId` VARCHAR(191) NOT NULL,
    `tipe` ENUM('RESERVATION', 'RESERVATION_RELEASE', 'HANDOVER', 'RETURN_GOOD', 'RETURN_DAMAGED', 'MAINTENANCE_COMPLETED', 'ADJUSTMENT') NOT NULL,
    `jumlah` INTEGER NOT NULL,
    `stokTersediaDelta` INTEGER NOT NULL DEFAULT 0,
    `stokDipesanDelta` INTEGER NOT NULL DEFAULT 0,
    `stokDipinjamDelta` INTEGER NOT NULL DEFAULT 0,
    `stokPerawatanDelta` INTEGER NOT NULL DEFAULT 0,
    `keterangan` TEXT NULL,
    `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `stock_movements_alatId_createdAt_idx`(`alatId`, `createdAt`),
    INDEX `stock_movements_peminjamanId_idx`(`peminjamanId`),
    INDEX `stock_movements_maintenanceId_idx`(`maintenanceId`),
    INDEX `stock_movements_userId_idx`(`userId`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateTable
CREATE TABLE `activity_logs` (
    `id` VARCHAR(191) NOT NULL,
    `userId` VARCHAR(191) NOT NULL,
    `action` VARCHAR(191) NOT NULL,
    `entityType` VARCHAR(191) NOT NULL,
    `entityId` VARCHAR(191) NOT NULL,
    `description` TEXT NULL,
    `createdAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),

    INDEX `activity_logs_userId_createdAt_idx`(`userId`, `createdAt`),
    INDEX `activity_logs_entityType_entityId_idx`(`entityType`, `entityId`),
    PRIMARY KEY (`id`)
) DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- CreateIndex
CREATE INDEX `peminjaman_status_idx` ON `peminjaman`(`status`);

-- CreateIndex
CREATE INDEX `peminjaman_tanggalKembali_idx` ON `peminjaman`(`tanggalKembali`);

-- CreateIndex
CREATE INDEX `peminjaman_approvedById_idx` ON `peminjaman`(`approvedById`);

-- AddForeignKey
ALTER TABLE `peminjaman` ADD CONSTRAINT `peminjaman_approvedById_fkey` FOREIGN KEY (`approvedById`) REFERENCES `users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `peminjaman` ADD CONSTRAINT `peminjaman_handedOverById_fkey` FOREIGN KEY (`handedOverById`) REFERENCES `users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `peminjaman` ADD CONSTRAINT `peminjaman_returnedById_fkey` FOREIGN KEY (`returnedById`) REFERENCES `users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `detail_peminjaman` ADD CONSTRAINT `detail_peminjaman_peminjamanId_fkey` FOREIGN KEY (`peminjamanId`) REFERENCES `peminjaman`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `detail_peminjaman` ADD CONSTRAINT `detail_peminjaman_alatId_fkey` FOREIGN KEY (`alatId`) REFERENCES `alat`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `maintenance` ADD CONSTRAINT `maintenance_alatId_fkey` FOREIGN KEY (`alatId`) REFERENCES `alat`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `maintenance` ADD CONSTRAINT `maintenance_peminjamanId_fkey` FOREIGN KEY (`peminjamanId`) REFERENCES `peminjaman`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `maintenance` ADD CONSTRAINT `maintenance_reportedById_fkey` FOREIGN KEY (`reportedById`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `maintenance` ADD CONSTRAINT `maintenance_handledById_fkey` FOREIGN KEY (`handledById`) REFERENCES `users`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `stock_movements` ADD CONSTRAINT `stock_movements_alatId_fkey` FOREIGN KEY (`alatId`) REFERENCES `alat`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `stock_movements` ADD CONSTRAINT `stock_movements_peminjamanId_fkey` FOREIGN KEY (`peminjamanId`) REFERENCES `peminjaman`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `stock_movements` ADD CONSTRAINT `stock_movements_maintenanceId_fkey` FOREIGN KEY (`maintenanceId`) REFERENCES `maintenance`(`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `stock_movements` ADD CONSTRAINT `stock_movements_userId_fkey` FOREIGN KEY (`userId`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE `activity_logs` ADD CONSTRAINT `activity_logs_userId_fkey` FOREIGN KEY (`userId`) REFERENCES `users`(`id`) ON DELETE RESTRICT ON UPDATE CASCADE;
