import { useParams } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import AdminPinjamanAngsuranPage from "@/pages/admin/pinjaman/angsuran";

export default function AdminPinjamanPembayaranDetailPage() {
  const { id } = useParams();
  return (
    <AdminPinjamanAngsuranPage
      openDetailId={id}
      returnTo={ROUTES.admin.pinjaman.angsuran}
      defaultMainTab="PAYMENTS"
    />
  );
}
