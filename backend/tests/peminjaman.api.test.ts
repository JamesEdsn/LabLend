
import assert from "node:assert/strict";
import { once } from "node:events";
import type { AddressInfo } from "node:net";
import test from "node:test";
import type { Express } from "express";
import jwt from "jsonwebtoken";

import { createApp } from "../src/app.js";
import type { PeminjamanInput } from "../src/models/peminjaman.model.js";
import type {
  PeminjamanRecord,
  PeminjamanRepositoryPort,
} from "../src/routes/peminjaman.routes.js";

process.env.JWT_SECRET ??= "test_secret_for_lablend_api_tests";

const JWT_SECRET = process.env.JWT_SECRET;

const userA = "user-test-a";
const userB = "user-test-b";

function makeToken(userId: string) {
  return jwt.sign({ userId, role: "STUDENT" }, JWT_SECRET, {
    expiresIn: "1h",
  });
}

const tokenA = makeToken(userA);
const tokenB = makeToken(userB);

const authHeaders = (token = tokenA) => ({
  Authorization: `Bearer ${token}`,
});

const validInput: PeminjamanInput = {
  tanggalKembali: "2026-12-25",
  items: [
    {
      alatId: "alat-laptop",
      jumlah: 2,
    },
  ],
};

function makeRepository(initial: PeminjamanRecord[] = []) {
  let records = [...initial];
  let nextId = initial.length + 1;

  const repository: PeminjamanRepositoryPort = {
    findAll: async (userId) =>
      records.filter((record) => record.userId === userId),

    findById: async (id, userId) =>
      records.find(
        (record) => record.id === id && record.userId === userId,
      ) ?? null,

    create: async (_input, userId) => {
      const record: PeminjamanRecord = {
        id: `test-${nextId++}`,
        userId,
      };

      records = [record, ...records];
      return record;
    },

    approve: async () => ({
      id: "peminjaman-1",
      userId: "user-1",
    }),

    reject: async () => ({
      id: "peminjaman-1",
      userId: "user-1",
    }),

    handover: async () => ({
      id: "peminjaman-1",
      userId: "user-1",
    }),

    requestReturn: async (id, userId) => {
    const record = records.find(
      (item) => item.id === id && item.userId === userId,
    );

    return record ?? null;
  },

  inspectReturn: async () => null,
  cancel: async () => null,
};

  return {
    repository,
    getRecords: () => [...records],
  };
}

async function withServer<T>(
  app: Express,
  run: (baseUrl: string) => Promise<T>,
) {
  const server = app.listen(0, "127.0.0.1");
  await once(server, "listening");

  const address = server.address() as AddressInfo;

  try {
    return await run(`http://127.0.0.1:${address.port}`);
  } finally {
    await new Promise<void>((resolve, reject) => {
      server.close((error) => (error ? reject(error) : resolve()));
    });
  }
}

test("GET mengembalikan data peminjaman milik user", async () => {
  const { repository } = makeRepository([
    { id: "p-1", userId: userA },
    { id: "p-2", userId: userB },
  ]);

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      headers: authHeaders(tokenA),
    });

    const body = await response.json() as {
      success: boolean;
      data: PeminjamanRecord[];
    };

    assert.equal(response.status, 200);
    assert.equal(body.success, true);
    assert.equal(body.data.length, 1);
    assert.equal(body.data[0].id, "p-1");
  });
});

test("GET mengembalikan array kosong jika user belum punya data", async () => {
  const { repository } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      headers: authHeaders(tokenA),
    });

    const body = await response.json() as {
      success: boolean;
      data: unknown[];
    };

    assert.equal(response.status, 200);
    assert.deepEqual(body.data, []);
  });
});

test("POST berhasil membuat pengajuan peminjaman", async () => {
  const { repository, getRecords } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      method: "POST",
      headers: {
        ...authHeaders(tokenA),
        "Content-Type": "application/json",
      },
      body: JSON.stringify(validInput),
    });

    const body = await response.json() as {
      success: boolean;
      data: PeminjamanRecord;
    };

    assert.equal(response.status, 201);
    assert.equal(body.success, true);
    assert.equal(body.data.userId, userA);
    assert.equal(getRecords().length, 1);
  });
});

test("POST menolak input peminjaman yang tidak valid", async () => {
  const { repository } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      method: "POST",
      headers: {
        ...authHeaders(tokenA),
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        ...validInput,
        items: [{ alatId: "alat-laptop", jumlah: 0 }],
      }),
    });

    assert.equal(response.status, 400);
  });
});

test("POST menolak pengajuan tanpa detail alat", async () => {
  const { repository } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      method: "POST",
      headers: {
        ...authHeaders(tokenA),
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        tanggalKembali: "2026-12-25",
        items: [],
      }),
    });

    assert.equal(response.status, 400);
  });
});

test("API mengembalikan 400 untuk JSON yang rusak", async () => {
  const { repository } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      method: "POST",
      headers: {
        ...authHeaders(tokenA),
        "Content-Type": "application/json",
      },
      body: '{"items":',
    });

    const body = await response.json() as {
      success: boolean;
      message: string;
    };

    assert.equal(response.status, 400);
    assert.equal(body.success, false);
    assert.equal(body.message, "Format JSON tidak valid");
  });
});

test("GET mengembalikan 404 jika ID tidak ditemukan", async () => {
  const { repository } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(
      `${baseUrl}/api/peminjaman/missing-id`,
      { headers: authHeaders(tokenA) },
    );

    assert.equal(response.status, 404);
  });
});

test("User B tidak bisa melihat data milik User A", async () => {
  const { repository } = makeRepository([
    { id: "private-a", userId: userA },
  ]);

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(
      `${baseUrl}/api/peminjaman/private-a`,
      { headers: authHeaders(tokenB) },
    );

    assert.equal(response.status, 404);
  });
});

test("API menolak request tanpa token", async () => {
  const { repository } = makeRepository();

  await withServer(createApp(repository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`);

    assert.equal(response.status, 401);
  });
});

test("API mengembalikan 500 saat repository gagal", async () => {
  const baseRepository = makeRepository().repository;

  const brokenRepository: PeminjamanRepositoryPort = {
    ...baseRepository,
    findAll: async () => {
      throw new Error("Simulated database outage");
    },
  };

  await withServer(createApp(brokenRepository), async (baseUrl) => {
    const response = await fetch(`${baseUrl}/api/peminjaman`, {
      headers: authHeaders(tokenA),
    });

    const body = await response.json() as {
      success: boolean;
      message: string;
    };

    assert.equal(response.status, 500);
    assert.equal(body.success, false);
  });
});
