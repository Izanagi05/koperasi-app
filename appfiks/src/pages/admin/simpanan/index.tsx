import SavingsTransactionsView from "@/components/savings/SavingsTransactionsView";

/**
 * Halaman Utama Ringkasan & Transaksi Simpanan Koperasi.
 * Menyatukan ringkasan akumulasi jenis simpanan, verifikasi setoran/penarikan,
 * dan pencatatan mutasi simpanan manual (CRUD) dalam satu halaman terpadu.
 */
export default function AdminSimpananIndexPage() {
  return <SavingsTransactionsView />;
}
