import { Navigate } from "react-router-dom";

export default function RedirectToFinanceModalPage() {
  return <Navigate to="/admin/keuangan/pengeluaran?modal=baru" replace />;
}
