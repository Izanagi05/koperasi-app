// =============================================================================
//  MOCK BACKEND — mensimulasikan BE memakai file JSON di server/data/*.json
//  Dipakai otomatis oleh `npm run dev` (lewat plugin Vite di vite.config.js)
//  atau berdiri sendiri lewat `npm run mock` (server/index.js).
//
//  Saat BE asli sudah siap: ubah VITE_API_URL di .env, lalu file ini tidak
//  dipakai lagi. Bentuk respons dibuat sama seperti yang diharapkan service:
//      { success: true, data: ... }  atau  { success: false, message: "..." }
// =============================================================================
import fs from "node:fs";
import type { IncomingMessage, ServerResponse } from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";

// eslint-disable-next-line @typescript-eslint/no-explicit-any
type Row = Record<string, any>;

interface ResourceDef {
  table: string;
  pk: string;
  unique?: string[];
  created?: string;
  updated?: string;
  updatedBy?: string;
  cascade?: [table: string, fk: string][];
  readOnly?: boolean;
}

const DATA_DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), "data");
const PERSIST = process.env.MOCK_PERSIST === "true"; // true = tulis balik ke file JSON
const DELAY = Number(process.env.MOCK_DELAY ?? 120); // simulasi latensi jaringan (ms)

// slug URL -> definisi tabel
const resources: Record<string, ResourceDef> = {
  peran: {
    table: "peran",
    pk: "id_peran",
    unique: ["nama"],
    created: "dibuat_pada",
    updated: "diperbarui_pada",
    cascade: [["peran_hak_akses", "id_peran"]],
  },
  "hak-akses": {
    table: "hak_akses",
    pk: "id_hak_akses",
    unique: ["kode"],
    created: "dibuat_pada",
    cascade: [["peran_hak_akses", "id_hak_akses"]],
  },
  pengguna: {
    table: "pengguna",
    pk: "id_pengguna",
    unique: ["nama_pengguna", "email"],
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  anggota: {
    table: "anggota",
    pk: "id_anggota",
    unique: ["nomor_anggota", "nik"],
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  simpanan: {
    table: "simpanan",
    pk: "id_simpanan",
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  "transaksi-simpanan": {
    table: "transaksi_simpanan",
    pk: "id_transaksi_simpanan",
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  pinjaman: {
    table: "pinjaman",
    pk: "id_pinjaman",
    unique: ["nomor_pengajuan"],
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  "persetujuan-pinjaman": { table: "persetujuan_pinjaman", pk: "id_persetujuan" },
  "pencairan-pinjaman": { table: "pencairan_pinjaman", pk: "id_pencairan", created: "dibuat_pada" },
  "periode-pinjaman": {
    table: "periode_pinjaman",
    pk: "id_periode_pinjaman",
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  "angsuran-pinjaman": {
    table: "angsuran_pinjaman",
    pk: "id_angsuran",
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  "pembayaran-pinjaman": {
    table: "pembayaran_pinjaman",
    pk: "id_pembayaran_pinjaman",
    unique: ["nomor_kwitansi"],
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  "jenis-transaksi": {
    table: "jenis_transaksi_keuangan",
    pk: "id_jenis_transaksi",
    unique: ["kode"],
  },
  "transaksi-keuangan": {
    table: "transaksi_keuangan",
    pk: "id_transaksi_keuangan",
    created: "dibuat_pada",
    updated: "diperbarui_pada",
  },
  "transaksi-kas": { table: "transaksi_kas", pk: "id_transaksi_kas" },
  "log-audit": { table: "log_audit", pk: "id_log_audit", readOnly: true },
  "pengaturan-sistem": {
    table: "pengaturan_sistem",
    pk: "id_pengaturan",
    unique: ["kunci_pengaturan"],
    updated: "diperbarui_pada",
    updatedBy: "diperbarui_oleh",
  },
};

// ---------------------------------------------------------------- data (JSON)
const dayToken = /^@([+-]\d+)d$/; // "@-4d" = 4 hari lalu, "@+3d" = 3 hari lagi (agar data demo selalu segar)
const resolveDates = (v: unknown): unknown => {
  const m = typeof v === "string" ? dayToken.exec(v) : null;
  return m ? new Date(Date.now() + Number(m[1]) * 864e5).toISOString().slice(0, 10) : v;
};

const db: Record<string, Row[]> = {};
for (const file of fs.readdirSync(DATA_DIR).filter((f) => f.endsWith(".json"))) {
  const rows: Row[] = JSON.parse(fs.readFileSync(path.join(DATA_DIR, file), "utf8"));
  db[file.replace(".json", "")] = rows.map((r) =>
    Object.fromEntries(Object.entries(r).map(([k, v]) => [k, resolveDates(v)])),
  );
}
const save = (table: string) =>
  PERSIST &&
  fs.writeFileSync(path.join(DATA_DIR, `${table}.json`), JSON.stringify(db[table], null, 2) + "\n");

// -------------------------------------------------------------------- helpers
const now = () => new Date().toISOString();
const nextId = (table: string, pk: string) => db[table].reduce((m, r) => Math.max(m, Number(r[pk]) || 0), 0) + 1;
const clean = (table: string, row: Row | undefined) => {
  if (!row) return row;
  const { kata_sandi, ...rest } = row; // sandi tidak pernah dikirim ke klien
  return table === "pengguna" ? rest : row;
};
const authUser = (u: Row) => ({
  ...clean("pengguna", u),
  nama_peran: db.peran.find((p) => p.id_peran === u.id_peran)?.nama ?? "—",
});
const permissionsOf = (user: Row) =>
  db.peran_hak_akses
    .filter((x) => x.id_peran === user.id_peran)
    .map((x) => db.hak_akses.find((h) => h.id_hak_akses === x.id_hak_akses)?.kode)
    .filter(Boolean);

const audit = (
  req: IncomingMessage,
  user: Row | null,
  aksi: string,
  table: string,
  id: number | null,
  before: Row | null | undefined,
  after: Row | null,
) => {
  if (table === "log_audit") return;
  db.log_audit.push({
    id_log_audit: nextId("log_audit", "id_log_audit"),
    id_pengguna: user?.id_pengguna ?? null,
    id_peran: user?.id_peran ?? null,
    aksi,
    modul: table,
    nama_tabel: table,
    id_data: id ?? null,
    deskripsi: `${aksi} data pada ${table}${id ? ` (#${id})` : ""}`,
    data_sebelumnya: before ? JSON.stringify(clean(table, before)) : null,
    data_sesudahnya: after ? JSON.stringify(clean(table, after)) : null,
    alamat_ip: req.socket?.remoteAddress ?? "127.0.0.1",
    agen_pengguna: req.headers["user-agent"] ?? "-",
    dibuat_pada: now(),
  });
  save("log_audit");
};

const userFromToken = (req: IncomingMessage) => {
  const token = (req.headers.authorization ?? "").replace("Bearer ", "");
  const id = Number(token.match(/^mock-token-(\d+)$/)?.[1]);
  const user = db.pengguna.find((p) => p.id_pengguna === id);
  return user?.status_aktif ? user : null;
};

class HttpError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

const checkUnique = (def: ResourceDef, body: Row, selfId: number | null) => {
  for (const f of def.unique ?? []) {
    const v = body[f];
    if (v === undefined || v === null || v === "") continue;
    const dup = db[def.table].some(
      (r) => r[def.pk] !== selfId && String(r[f]).toLowerCase() === String(v).toLowerCase(),
    );
    if (dup) throw new HttpError(422, `${f.replace(/_/g, " ")} "${v}" sudah digunakan.`);
  }
};

const readBody = (req: IncomingMessage) =>
  new Promise<Row>((resolve, reject) => {
    let raw = "";
    req.on("data", (c: Buffer) => (raw += c));
    req.on("end", () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        reject(new HttpError(400, "Body bukan JSON yang valid."));
      }
    });
  });

// ------------------------------------------------------------------ dashboard
const sum = (a: Row[], k: string) => a.reduce((s, r) => s + Number(r[k] || 0), 0);
function dashboardSummary() {
  const simpanan = db.simpanan.filter((s) => s.status === "Aktif");
  const berjalan = db.pinjaman.filter((p) => p.status === "Dicairkan");
  const nextWeek = new Date(Date.now() + 7 * 864e5).toISOString().slice(0, 10);
  const jatuhTempo = db.angsuran_pinjaman.filter(
    (a) => a.status !== "Lunas" && a.tanggal_jatuh_tempo <= nextWeek,
  );
  const nama = (id: number) => db.anggota.find((a) => a.id_anggota === id)?.nama_lengkap ?? "—";
  const pengguna = (id: number | null) => db.pengguna.find((u) => u.id_pengguna === id)?.nama_pengguna ?? "—";
  return {
    anggotaAktif: db.anggota.filter((a) => a.status_keanggotaan === "Aktif").length,
    totalSimpanan: sum(simpanan, "nominal"),
    simpananPerJenis: ["Pokok", "Wajib", "Sukarela"].map((jenis) => ({
      jenis,
      nominal: sum(
        simpanan.filter((s) => s.jenis === jenis),
        "nominal",
      ),
    })),
    pinjamanBerjalan: { jumlah: berjalan.length, sisa: sum(berjalan, "sisa_pinjaman") },
    saldoKas:
      sum(
        db.transaksi_kas.filter((k) => k.jenis === "Masuk"),
        "nominal",
      ) -
      sum(
        db.transaksi_kas.filter((k) => k.jenis === "Keluar"),
        "nominal",
      ),
    menungguPersetujuan: db.pinjaman.filter((p) => ["Diproses", "Ditunda"].includes(p.status))
      .length,
    angsuranJatuhTempo: { jumlah: jatuhTempo.length, total: sum(jatuhTempo, "sisa_tagihan") },
    pengajuanTerbaru: db.pinjaman
      .slice(-4)
      .reverse()
      .map((p) => ({ ...p, nama_anggota: nama(p.id_anggota) })),
    aktivitasTerakhir: db.log_audit
      .slice(-5)
      .reverse()
      .map((l) => ({ ...l, nama_pengguna: pengguna(l.id_pengguna) })),
  };
}

// --------------------------------------------------------------------- router
async function route(
  req: IncomingMessage,
  res: ServerResponse,
  url: URL,
  method: string,
): Promise<void> {
  const parts = url.pathname.split("/").filter(Boolean); // mis. ["anggota", "3"]
  const send = (status: number, body: unknown) => {
    res.writeHead(status, { "Content-Type": "application/json" });
    res.end(JSON.stringify(body));
  };
  const ok = (data: unknown, status = 200) => send(status, { success: true, data });

  // ---- auth
  if (parts[0] === "auth" && parts[1] === "login" && method === "POST") {
    const { identitas, sandi } = await readBody(req);
    const u = db.pengguna.find((p) => p.nama_pengguna === identitas || p.email === identitas);
    if (!u || u.kata_sandi !== sandi)
      throw new HttpError(401, "Nama pengguna/email atau kata sandi salah.");
    if (!u.status_aktif) throw new HttpError(403, "Akun dinonaktifkan. Hubungi administrator.");
    u.terakhir_login_pada = now();
    save("pengguna");
    return ok({
      token: `mock-token-${u.id_pengguna}`,
      user: authUser(u),
      permissions: permissionsOf(u),
    });
  }

  // ---- semua route di bawah ini wajib login
  const user = userFromToken(req);
  if (!user) throw new HttpError(401, "Sesi berakhir. Silakan login kembali.");

  if (parts[0] === "auth" && parts[1] === "me")
    return ok({ user: authUser(user), permissions: permissionsOf(user) });
  if (parts[0] === "dashboard" && parts[1] === "summary") return ok(dashboardSummary());

  // ---- peran_hak_akses (PK komposit)
  if (parts[0] === "peran-hak-akses") {
    if (method === "GET") return ok(db.peran_hak_akses);
    if (method === "POST") {
      const { id_peran, id_hak_akses } = await readBody(req);
      const row = { id_peran: Number(id_peran), id_hak_akses: Number(id_hak_akses) };
      if (
        !db.peran_hak_akses.some(
          (x) => x.id_peran === row.id_peran && x.id_hak_akses === row.id_hak_akses,
        )
      ) {
        db.peran_hak_akses.push(row);
        save("peran_hak_akses");
        audit(req, user, "Tambah", "peran_hak_akses", null, null, row);
      }
      return ok(row, 201);
    }
    if (method === "DELETE" && parts.length === 3) {
      const [idPeran, idHak] = [Number(parts[1]), Number(parts[2])];
      const before = db.peran_hak_akses.find(
        (x) => x.id_peran === idPeran && x.id_hak_akses === idHak,
      );
      db.peran_hak_akses = db.peran_hak_akses.filter((x) => x !== before);
      save("peran_hak_akses");
      if (before) audit(req, user, "Hapus", "peran_hak_akses", null, before, null);
      return ok({ id_peran: idPeran, id_hak_akses: idHak });
    }
    throw new HttpError(405, "Metode tidak didukung.");
  }

  // ---- CRUD generik
  const def = resources[parts[0]];
  if (!def) throw new HttpError(404, "Endpoint tidak ditemukan.");
  const { table, pk } = def;
  const id = parts[1] !== undefined ? Number(parts[1]) : null;

  if (method === "GET" && id === null) return ok(db[table].map((r) => clean(table, r)));
  if (method === "GET") {
    const row = db[table].find((r) => r[pk] === id);
    if (!row) throw new HttpError(404, "Data tidak ditemukan.");
    return ok(clean(table, row));
  }
  if (def.readOnly) throw new HttpError(405, "Data ini hanya-baca.");

  if (method === "POST" && id === null) {
    const body = await readBody(req);
    checkUnique(def, body, null);
    const row = { ...body, [pk]: nextId(table, pk) };
    if (def.created) row[def.created] = now();
    if (def.updated) row[def.updated] = now();
    db[table].push(row);
    save(table);
    audit(req, user, "Tambah", table, row[pk], null, row);
    return ok(clean(table, row), 201);
  }

  const idx = db[table].findIndex((r) => r[pk] === id);
  if (idx === -1) throw new HttpError(404, "Data tidak ditemukan.");
  const before = db[table][idx];

  if (method === "PUT") {
    const body = await readBody(req);
    delete body[pk];
    if (table === "pengguna" && !body.kata_sandi) delete body.kata_sandi; // kosong = tidak diganti
    checkUnique(def, body, id);
    const row = { ...before, ...body };
    if (def.updated) row[def.updated] = now();
    if (def.updatedBy) row[def.updatedBy] = user.id_pengguna;
    db[table][idx] = row;
    save(table);
    audit(req, user, "Ubah", table, id, before, row);
    return ok(clean(table, row));
  }

  if (method === "DELETE") {
    db[table].splice(idx, 1);
    save(table);
    for (const [t, fk] of def.cascade ?? []) {
      db[t] = db[t].filter((r) => r[fk] !== id);
      save(t);
    }
    audit(req, user, "Hapus", table, id, before, null);
    return ok({ [pk]: id });
  }
  throw new HttpError(405, "Metode tidak didukung.");
}

/** Handler gaya connect: `req.url` harus sudah tanpa prefix "/api". */
export function createMockHandler() {
  return async (req: IncomingMessage, res: ServerResponse): Promise<void> => {
    res.setHeader("Access-Control-Allow-Origin", "*");
    res.setHeader("Access-Control-Allow-Headers", "Content-Type, Authorization");
    res.setHeader("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS");
    if (req.method === "OPTIONS") {
      res.writeHead(204);
      res.end();
      return;
    }
    try {
      if (DELAY) await new Promise((r) => setTimeout(r, DELAY));
      await route(req, res, new URL(req.url ?? "/", "http://mock"), req.method ?? "GET");
    } catch (e) {
      const status = e instanceof HttpError ? e.status : 500;
      if (status === 500) console.error("[mock-api]", e);
      res.writeHead(status, { "Content-Type": "application/json" });
      res.end(JSON.stringify({ success: false, message: e instanceof Error ? e.message : String(e) }));
    }
  };
}
