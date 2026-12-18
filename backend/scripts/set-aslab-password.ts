
import bcrypt from "bcryptjs";
import { prisma } from "../src/database.js";

async function main() {
  const email = "admin@lablend.com";
  const newPassword = process.env.ASLAB_NEW_PASSWORD;

  if (!newPassword || newPassword.length < 8) {
    throw new Error("Password baru belum diatur atau kurang dari 8 karakter.");
  }

  const user = await prisma.user.findUnique({
    where: { email },
  });

  if (!user) {
    throw new Error(`Akun ${email} tidak ditemukan.`);
  }

  if (user.role !== "ASLAB") {
    throw new Error("Akun ini bukan akun ASLAB. Proses dibatalkan.");
  }

  const passwordHash = await bcrypt.hash(newPassword, 12);

  await prisma.user.update({
    where: { email },
    data: { passwordHash },
  });

  console.log("Password akun ASLAB berhasil diperbarui.");
  console.log(`Email: ${email}`);
  console.log(`Role: ${user.role}`);
}

main()
  .catch((error) => {
    console.error("Gagal memperbarui password:", error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
