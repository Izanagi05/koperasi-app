import { useAppDispatch } from "@/store/hooks";
import { reviewPinjamanApplication } from "@/store/slices/pinjamanSlice";
import PinjamanQueueView from "@/components/loans/LoanQueueView";

export default function AdminPinjamanPengajuanPage() {
  const dispatch = useAppDispatch();
  return <PinjamanQueueView title="Pengajuan Pinjaman" description="Bendahara, Ketua, atau Admin memeriksa kelengkapan pengajuan baru dan memberikan persetujuan tahap pertama sebelum persetujuan final." statuses={["SUBMITTED"]} action={{ label: "Tinjau & Setujui Tahap 1", permission: "loans.review", confirm: "Persetujuan tahap 1 dicatat dan dilanjutkan ke tahap persetujuan final.", run: (pinjamanId) => dispatch(reviewPinjamanApplication({ loanId: pinjamanId })).unwrap() }} />;
}
