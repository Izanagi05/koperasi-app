/**
 * Helper untuk me-resolve URL gambar/storage agar selalu valid di browser,
 * baik saat menggunakan path relatif (/storage/..., /assets/...), URL absolut, atau Base64.
 *
 * Mendukung akses lintas perangkat / Wi-Fi LAN (misal MacBook / HP membuka web via IP lokal):
 * - Jika backend mengembalikan URL dengan host localhost / 127.0.0.1, di-normalize menjadi path relatif
 *   sehingga browser meminta aset melalui host/origin yang sedang aktif (melalui reverse proxy Vite).
 * - URL eksternal (Unsplash, CDN, dll) atau data URL (base64/blob) dipertahankan apa adanya.
 */

// Fallback SVG data URI (Ikon Dokumen / Koperasi Elegan, tidak bergantung pada file eksternal)
export const DEFAULT_IMAGE_FALLBACK =
  "data:image/svg+xml;utf8," +
  encodeURIComponent(`
    <svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 200 200" fill="none">
      <rect width="200" height="200" rx="16" fill="#F1F5F3"/>
      <rect x="50" y="40" width="100" height="120" rx="10" fill="#FFFFFF" stroke="#09A46E" stroke-width="4"/>
      <path d="M70 70h60M70 95h60M70 120h40" stroke="#09A46E" stroke-width="4" stroke-linecap="round"/>
      <circle cx="100" cy="100" r="15" fill="#E8F7F1"/>
      <path d="M93 100l5 5 10-10" stroke="#09A46E" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>
  `.trim());

export function resolveImageUrl(url?: string | null, fallback = DEFAULT_IMAGE_FALLBACK): string {
  if (!url || typeof url !== "string") return fallback;
  let trimmed = url.trim();
  if (!trimmed) return fallback;

  // 1. Base64 data URI atau Blob URL -> Langsung kembalikan
  if (trimmed.startsWith("data:") || trimmed.startsWith("blob:")) {
    return trimmed;
  }

  // 2. Ambil origin backend dari VITE_API_BASE_URL jika ada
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

  // 3. Jika url adalah URL absolut (http:// atau https://)
  if (trimmed.startsWith("http://") || trimmed.startsWith("https://")) {
    try {
      const parsedUrl = new URL(trimmed);
      const isLocalHost =
        parsedUrl.hostname === "localhost" ||
        parsedUrl.hostname === "127.0.0.1" ||
        parsedUrl.hostname === "0.0.0.0";

      // Jika frontend dibuka dari HTTPS (misal Cloudflare tunnel / ngrok / live)
      // dan backend mengembalikan http://localhost:.../storage/..., ubah ke relative path /storage/...
      // agar tidak diblokir oleh Mixed Content Security Policy di browser
      if (typeof window !== "undefined") {
        const isCurrentHttps = window.location.protocol === "https:";
        const isCurrentRemote =
          window.location.hostname !== "localhost" &&
          window.location.hostname !== "127.0.0.1";

        if ((isCurrentHttps || isCurrentRemote) && isLocalHost) {
          return `${parsedUrl.pathname}${parsedUrl.search}`;
        }
      }

      // Jika backendOrigin dikonfigurasi dan berbeda host, sesuaikan jika merujuk ke backend storage
      if (backendOrigin && isLocalHost && (parsedUrl.pathname.startsWith("/storage") || parsedUrl.pathname.startsWith("/api"))) {
        return `${backendOrigin}${parsedUrl.pathname}${parsedUrl.search}`;
      }

      return trimmed;
    } catch {
      return trimmed;
    }
  }

  // 4. URL Relatif
  const cleanPath = trimmed.startsWith("/") ? trimmed : `/${trimmed}`;

  // Jika diawali /storage/...
  if (cleanPath.startsWith("/storage/")) {
    if (backendOrigin) {
      return `${backendOrigin}${cleanPath}`;
    }
    return cleanPath;
  }

  // 5. Jika diawali /api/anggota/.../foto-ktp
  if (cleanPath.startsWith("/api/anggota/") && cleanPath.includes("/foto-ktp")) {
    if (backendOrigin) {
      return `${backendOrigin}${cleanPath}`;
    }
    return cleanPath;
  }

  // 6. Path aset frontend lainnya (misal /assets/...)
  if (backendOrigin && !cleanPath.startsWith("/assets/")) {
    return `${backendOrigin}${cleanPath}`;
  }

  return cleanPath;
}

/**
 * Helper untuk mengunduh gambar secara langsung (misal QRIS koperasi).
 */
export async function downloadImage(url: string, filename = "qris-koperasi.png"): Promise<void> {
  try {
    const resolved = resolveImageUrl(url);
    const response = await fetch(resolved);
    const blob = await response.blob();
    const objectUrl = window.URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = objectUrl;
    link.download = filename;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
    window.URL.revokeObjectURL(objectUrl);
  } catch {
    window.open(url, "_blank");
  }
}

