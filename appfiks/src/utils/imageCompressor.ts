export const DEFAULT_MAX_IMAGE_BYTES = 5 * 1024 * 1024; // 5 MB

export interface CompressImageOptions {
  maxDimension?: number;
  maxBytes?: number;
  quality?: number;
}

const MIME_BY_FORMAT: Record<string, string> = {
  "image/webp": "webp",
  "image/jpeg": "jpg",
};

/**
 * Mengubah Blob menjadi Data URI base64.
 */
export function blobToDataUrl(blob: Blob): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === "string") {
        resolve(reader.result);
      } else {
        reject(new Error("Gagal mengonversi gambar ke Data URL."));
      }
    };
    reader.onerror = () => reject(reader.error ?? new Error("Gagal membaca blob."));
    reader.readAsDataURL(blob);
  });
}

async function decodeImageSource(
  file: File
): Promise<{
  width: number;
  height: number;
  draw: (ctx: CanvasRenderingContext2D, w: number, h: number) => void;
  cleanup: () => void;
}> {
  // createImageBitmap menghormati orientasi EXIF kamera HP (imageOrientation: "from-image")
  // serta jauh lebih hemat memori untuk foto beresolusi tinggi daripada FileReader DataURL.
  if (typeof window !== "undefined" && typeof window.createImageBitmap === "function") {
    try {
      const bitmap = await window.createImageBitmap(file, {
        imageOrientation: "from-image",
      });
      return {
        width: Math.max(1, bitmap.width),
        height: Math.max(1, bitmap.height),
        draw: (ctx, w, h) => ctx.drawImage(bitmap, 0, 0, w, h),
        cleanup: () => bitmap.close(),
      };
    } catch {
      // Fallback ke HTMLImageElement via ObjectURL bila codec/opsi bitmap tidak didukung
    }
  }

  const objectUrl = URL.createObjectURL(file);
  try {
    const img = await new Promise<HTMLImageElement>((resolve, reject) => {
      const el = new window.Image();
      el.onload = () => resolve(el);
      el.onerror = () => reject(new Error("Gagal memuat file gambar."));
      el.src = objectUrl;
    });

    return {
      width: Math.max(1, img.naturalWidth || img.width),
      height: Math.max(1, img.naturalHeight || img.height),
      draw: (ctx, w, h) => ctx.drawImage(img, 0, 0, w, h),
      cleanup: () => URL.revokeObjectURL(objectUrl),
    };
  } catch (err) {
    URL.revokeObjectURL(objectUrl);
    throw err;
  }
}

function encodeCanvasToBlob(
  canvas: HTMLCanvasElement,
  mimeType: string,
  quality: number
): Promise<Blob | null> {
  return new Promise((resolve) => {
    canvas.toBlob((blob) => resolve(blob), mimeType, quality);
  });
}

/**
 * Mengompresi file gambar ukuran berapa pun di sisi client (Canvas) agar ukuran hasil
 * selalu <= maxBytes (default 5 MB) sebelum diunggah ke backend/VPS.
 */
export async function compressImageFile(
  file: File,
  options: CompressImageOptions = {}
): Promise<File> {
  const maxDimension = Math.max(240, options.maxDimension ?? 1600);
  const maxBytes = Math.max(50 * 1024, options.maxBytes ?? DEFAULT_MAX_IMAGE_BYTES);
  const initialQuality = Math.min(0.92, Math.max(0.4, options.quality ?? 0.82));

  // Pertahankan SVG mentah (sudah berbasis vektor ringan, bukan untuk raster Canvas)
  if (file.type === "image/svg+xml") {
    return file;
  }

  if (!file.type.startsWith("image/")) {
    return file;
  }

  let decoded: Awaited<ReturnType<typeof decodeImageSource>> | null = null;
  try {
    decoded = await decodeImageSource(file);
    let currMaxDim = maxDimension;
    let bestBlob: Blob | null = null;
    let bestMime = "image/jpeg";

    for (let dimStep = 0; dimStep < 6; dimStep++) {
      const scale =
        decoded.width > currMaxDim || decoded.height > currMaxDim
          ? currMaxDim / Math.max(decoded.width, decoded.height)
          : 1;

      const targetW = Math.max(1, Math.round(decoded.width * scale));
      const targetH = Math.max(1, Math.round(decoded.height * scale));

      const canvas = document.createElement("canvas");
      canvas.width = targetW;
      canvas.height = targetH;
      const ctx = canvas.getContext("2d");

      if (!ctx) {
        return file;
      }

      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = "high";
      decoded.draw(ctx, targetW, targetH);

      const qualities =
        dimStep === 0
          ? [initialQuality, 0.72, 0.58, 0.44]
          : [0.68, 0.52, 0.38];

      // Coba WebP dulu (paling hemat ukuran), fallback ke JPEG bila browser tidak support toBlob WebP
      for (const mime of ["image/webp", "image/jpeg"] as const) {
        for (const q of qualities) {
          const blob = await encodeCanvasToBlob(canvas, mime, q);
          if (!blob || blob.size === 0) continue;

          // Pastikan browser benar-benar menghasilkan WebP bila diminta WebP
          if (mime === "image/webp" && blob.type !== "image/webp") {
            break;
          }

          if (!bestBlob || blob.size < bestBlob.size) {
            bestBlob = blob;
            bestMime = blob.type || mime;
          }

          if (blob.size <= maxBytes) {
            const ext = MIME_BY_FORMAT[blob.type] || (mime === "image/webp" ? "webp" : "jpg");
            const baseName = file.name.replace(/\.[^.]+$/, "") || "image";
            return new File([blob], `${baseName}.${ext}`, {
              type: blob.type || mime,
              lastModified: Date.now(),
            });
          }
        }

        if (bestBlob && bestBlob.type === "image/webp") {
          break;
        }
      }

      currMaxDim = Math.max(240, Math.round(currMaxDim * 0.72));
    }

    if (bestBlob && (bestBlob.size < file.size || bestBlob.size <= maxBytes)) {
      const ext = MIME_BY_FORMAT[bestMime] || "jpg";
      const baseName = file.name.replace(/\.[^.]+$/, "") || "image";
      return new File([bestBlob], `${baseName}.${ext}`, {
        type: bestMime,
        lastModified: Date.now(),
      });
    }

    return file;
  } catch (err) {
    console.warn("Kompresi gambar client fallback ke berkas awal:", err);
    return file;
  } finally {
    decoded?.cleanup();
  }
}

/**
 * Mengompresi file gambar dan mengembalikannya dalam format Data URL (<= maxBytes).
 */
export async function compressImageToDataUrl(
  file: File,
  options: CompressImageOptions = {}
): Promise<string> {
  const compressed = await compressImageFile(file, options);
  return blobToDataUrl(compressed);
}
