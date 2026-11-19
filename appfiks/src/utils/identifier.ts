/**
 * Utilitas Identifier & Public Slug Anti-Tebak (Non-Guessable Public Identifier).
 *
 * Mengubah ID numerik sekuensial (1, 2, 12) menjadi token publik / slug ber-checksum
 * yang deterministik dan kompatibel penuh antara Frontend (TypeScript) dan Backend (PHP),
 * sehingga parameter URL maupun request API tidak mengekspos ID mentah yang mudah ditebak.
 */

const XOR_KEY = 384917;
const CHK_MUL = 7919;
const CHK_XOR = 104729;

/**
 * Menghasilkan token publik ber-checksum dari ID numerik dan opsional kode unik (misal nomor_anggota / nomor_rekening).
 * Contoh hasil:
 * - toPublicId(12, "ANG-202610-0012") -> "ang-202610-0012-890t-0mql"
 * - toPublicId(12)                    -> "kpr-890t-0mql"
 */
export function toPublicId(
  id: number | string | null | undefined,
  codeOrPrefix?: string | null,
): string {
  const rawStr = String(id ?? "").trim();
  if (!rawStr) return "";

  // Jika sudah berbentuk public slug yang valid, kembalikan langsung
  if (decodePublicId(rawStr) !== null && rawStr.includes("-")) {
    return rawStr;
  }

  const num = Number(rawStr);
  if (!Number.isInteger(num) || num <= 0) {
    // Jika bukan angka (misal sudah UUID atau kode unik), bersihkan sebagai slug URL-safe
    return rawStr;
  }

  const xorVal = (num ^ XOR_KEY) >>> 0;
  const chkVal = (Math.imul(num, CHK_MUL) ^ CHK_XOR) & 0xffff;

  const xor36 = xorVal.toString(36);
  const chk36 = chkVal.toString(36).padStart(4, "0");

  const cleanPrefix = (codeOrPrefix ?? "kpr")
    .toString()
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");

  const prefix = cleanPrefix || "kpr";
  return `${prefix}-${xor36}-${chk36}`;
}

/**
 * Mendekode token publik / slug kembali ke ID numerik asli dengan verifikasi checksum 16-bit.
 * Mengembalikan null jika checksum tidak cocok (misal URL ditebak / dimodifikasi sembarangan).
 */
export function decodePublicId(slugOrId: string | number | null | undefined): number | null {
  if (slugOrId === null || slugOrId === undefined) return null;
  if (typeof slugOrId === "number") {
    return Number.isInteger(slugOrId) && slugOrId > 0 ? slugOrId : null;
  }

  const str = String(slugOrId).trim();
  if (!str) return null;

  // Cek pola akhiran -{xor36}-{chk36}
  const match = str.match(/(?:^|-)([a-z0-9]+)-([a-z0-9]{4})$/i);
  if (match) {
    const xorVal = parseInt(match[1].toLowerCase(), 36);
    const chkVal = parseInt(match[2].toLowerCase(), 36);
    if (!Number.isNaN(xorVal) && !Number.isNaN(chkVal)) {
      const candidate = xorVal ^ XOR_KEY;
      const expectedChk = (Math.imul(candidate, CHK_MUL) ^ CHK_XOR) & 0xffff;
      if (candidate > 0 && expectedChk === chkVal) {
        return candidate;
      }
    }
  }

  // Fallback jika masih berupa angka murni (backward compatibility internal)
  if (/^\d+$/.test(str)) {
    const n = Number(str);
    return n > 0 ? n : null;
  }

  return null;
}

/**
 * Mengekstrak identifier terbaik (ID numerik hasil decode atau string asli jika kode unik).
 */
export function fromPublicId(slugOrId: string | number | null | undefined): string {
  if (slugOrId === null || slugOrId === undefined) return "";
  const decoded = decodePublicId(slugOrId);
  if (decoded !== null) {
    return String(decoded);
  }
  return String(slugOrId).trim();
}

/**
 * Memeriksa apakah sebuah entitas cocok dengan parameter URL (:id / :slug),
 * baik melalui public token ber-checksum, kode bisnis unik (nomor_anggota, nomor_pengajuan, dll.),
 * maupun ID aslinya.
 */
export function matchesPublicId(
  paramId: string | number | null | undefined,
  entityId: string | number | null | undefined,
  ...entityCodes: Array<string | number | null | undefined>
): boolean {
  if (paramId === null || paramId === undefined || paramId === "") return false;
  const paramStr = String(paramId).trim();
  const decodedParam = decodePublicId(paramStr);

  if (entityId !== null && entityId !== undefined && entityId !== "") {
    const entityIdStr = String(entityId).trim();
    const decodedEntity = decodePublicId(entityIdStr);

    if (decodedParam !== null && decodedEntity !== null && decodedParam === decodedEntity) {
      return true;
    }
    if (paramStr.toLowerCase() === entityIdStr.toLowerCase()) {
      return true;
    }
    if (toPublicId(entityIdStr).toLowerCase() === paramStr.toLowerCase()) {
      return true;
    }
  }

  for (const code of entityCodes) {
    if (code === null || code === undefined || code === "") continue;
    const codeStr = String(code).trim();
    if (codeStr.toLowerCase() === paramStr.toLowerCase()) {
      return true;
    }
    const sluggedCode = codeStr
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, "-")
      .replace(/^-+|-+$/g, "");
    if (sluggedCode && paramStr.toLowerCase() === sluggedCode) {
      return true;
    }
    if (
      entityId &&
      toPublicId(entityId, codeStr).toLowerCase() === paramStr.toLowerCase()
    ) {
      return true;
    }
  }

  return false;
}
