import { useState, useEffect, useCallback } from "react";
import { pengaturanApi, type PaymentQrisInfo } from "@/services/api/pengaturanApi";
import { downloadImage, resolveImageUrl } from "@/utils/imageUrl";

const DEFAULT_PAYMENT_INFO: PaymentQrisInfo = {
  nama_bank: "Bank Mandiri / BCA",
  nomor_rekening: "123-00-9876543-1",
  atas_nama: "KOPERASI JASA SIMPAN PINJAM",
  qris_image_url: "https://api.qrserver.com/v1/create-qr-code/?size=400x400&data=KOPERASI-SETORAN-QRIS",
  has_custom_qris: false,
  qris_download_url: "/api/pengaturan-pembayaran/download-qris",
};

export function usePaymentQris() {
  const [data, setData] = useState<PaymentQrisInfo>(DEFAULT_PAYMENT_INFO);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchPaymentInfo = useCallback(async () => {
    try {
      setLoading(true);
      setError(null);
      const res = await pengaturanApi.getPembayaranQris();
      if (res) {
        setData({
          ...res,
          qris_image_url: resolveImageUrl(res.qris_image_url),
        });
      }
    } catch (err: any) {
      setError(err?.message || "Gagal memuat informasi pembayaran QRIS");
      // Pertahankan default fallback agar tampilan tidak kosong
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void fetchPaymentInfo();
  }, [fetchPaymentInfo]);

  const handleDownloadQris = useCallback(async (customFilename = "qris-koperasi.png") => {
    if (!data.qris_image_url) return;
    await downloadImage(data.qris_image_url, customFilename);
  }, [data.qris_image_url]);

  return {
    paymentInfo: data,
    loading,
    error,
    refetch: fetchPaymentInfo,
    downloadQris: handleDownloadQris,
  };
}
