/**
 * Helper untuk me-resolve URL gambar/storage agar selalu valid di browser,
 * baik saat menggunakan path relatif (/storage/..., /assets/...), URL absolut, atau Base64.
 *
 * Mendukung akses lintas perangkat / Wi-Fi LAN (misal MacBook / HP membuka web via IP lokal):
 * - Jika backend mengembalikan URL dengan host localhost / 127.0.0.1, di-normalize menjadi path relatif
 *   sehingga browser meminta aset melalui host/origin yang sedang aktif (melalui reverse proxy Vite).
 * - URL eksternal (Unsplash, CDN, dll) atau data URL (base64/blob) dipertahankan apa adanya.
 */
export function resolveImageUrl(url?: string | null, fallback = "/assets/logo.png"): string {
  if (!url || typeof url !== "string") return fallback;
  let trimmed = url.trim();
  if (!trimmed) return fallback;

  // Data image base64 atau blob URL tidak perlu diubah
  if (trimmed.startsWith("data:") || trimmed.startsWith("blob:")) {
    return trimmed;
  }

  // Jika berupa URL absolute
  if (trimmed.startsWith("http://") || trimmed.startsWith("https://")) {
    try {
      const parsed = new URL(trimmed);
      // Jika host mengarah ke localhost / 127.0.0.1 / 0.0.0.0 (alamat loopback dev server):
      // Ubah menjadi relative path agar request di MacBook/HP via Wi-Fi tidak nyasar ke localhost MacBook
      if (
        parsed.hostname === "localhost" ||
        parsed.hostname === "127.0.0.1" ||
        parsed.hostname === "0.0.0.0"
      ) {
        trimmed = parsed.pathname + parsed.search;
      } else {
        // Domain publik/eksternal asli (misal https://images.unsplash.com/...)
        return trimmed;
      }
    } catch {
      // Abaikan bila gagal parse URL
    }
  }

  const cleanPath = trimmed.startsWith("/") ? trimmed : `/${trimmed}`;

  // Ambil origin backend dari VITE_API_BASE_URL jika dikonfigurasi khusus
  const configuredApiUrl = (import.meta.env.VITE_API_BASE_URL || "").trim();
  let backendOrigin = "";

  if (configuredApiUrl.startsWith("http://") || configuredApiUrl.startsWith("https://")) {
    try {
      const parsed = new URL(configuredApiUrl);
      if (
        parsed.hostname !== "localhost" &&
        parsed.hostname !== "127.0.0.1" &&
        parsed.hostname !== "0.0.0.0"
      ) {
        backendOrigin = parsed.origin;
      }
    } catch {
      // fallback
    }
  }

  if (cleanPath.startsWith("/storage/") && backendOrigin) {
    return `${backendOrigin}${cleanPath}`;
  }

  return cleanPath;
}
