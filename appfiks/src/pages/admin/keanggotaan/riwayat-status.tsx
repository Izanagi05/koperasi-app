import { Link, useParams } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import { useAppSelector } from "@/store/hooks";
import { EmptyState } from "@/components/ui/EmptyState";
import PageHeader, { Card } from "@/components/common/PageHeader";
import AnggotaTimeline from "@/components/members/MemberTimeline";
import AnggotaStatusBadge from "@/components/members/MemberStatusBadge";
import { matchesPublicId, toPublicId } from "@/utils/identifier";

export default function AdminKeanggotaanRiwayatStatusPage() {
  const { id } = useParams();
  const anggota = useAppSelector((state) => state.anggota.allItems);
  const m = anggota.find((x) =>
    matchesPublicId(
      id,
      x.id_anggota ?? x.id,
      x.nomor_anggota,
      x.memberNumber,
      x.nomor_register,
      (x as any).public_id,
    ),
  );
  if (!m) return <EmptyState title="Anggota Tidak Ditemukan" action={<Link to={ROUTES.admin.keanggotaan.root} className="text-[#09A46E] font-semibold text-sm">← Daftar anggota</Link>} />;
  const memberIdStr = String(m.id_anggota ?? m.id);
  const publicSlug = toPublicId(memberIdStr, m.nomor_anggota || m.memberNumber);
  return (
    <div className="space-y-6">
      <PageHeader title={`Riwayat Status — ${m.fullName || m.nama_lengkap || "-"}`} description={m.memberNumber || m.nomor_anggota || "-"} actions={<><AnggotaStatusBadge status={((m.status_keanggotaan || m.status) as any) || "ACTIVE"} /><Link to={ROUTES.admin.keanggotaan.detail.replace(":id", publicSlug)} className="text-xs font-semibold text-[#526158] hover:text-[#17211C]">← Profil Anggota</Link></>} />
      <Card><AnggotaTimeline anggotaId={memberIdStr} /></Card>
    </div>
  );
}
