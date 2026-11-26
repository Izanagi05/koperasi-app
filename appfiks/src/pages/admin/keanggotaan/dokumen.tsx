import { Link, useParams } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import { useAnggotaFlow } from "@/components/members/useMemberFlow";
import { EmptyState } from "@/components/ui/EmptyState";
import PageHeader, { Card } from "@/components/common/PageHeader";
import AnggotaDocuments from "@/components/members/MemberDocuments";
import { useNotice } from "@/hooks/useNotice";
import { matchesPublicId, toPublicId } from "@/utils/identifier";

export default function AdminKeanggotaanDokumenPage() {
  const { id } = useParams();
  const { anggota, canVerify } = useAnggotaFlow();
  const [notice, notify] = useNotice();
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
      <PageHeader title={`Dokumen — ${m.fullName || m.nama_lengkap}`} description={m.memberNumber || m.nomor_anggota} actions={<Link to={ROUTES.admin.keanggotaan.detail.replace(":id", publicSlug)} className="text-xs font-semibold text-[#526158] hover:text-[#17211C]">← Profil Anggota</Link>} />
      {notice}
      <Card><AnggotaDocuments anggotaId={memberIdStr} canVerify={canVerify} canUpload={canVerify} onNotify={notify} /></Card>
    </div>
  );
}
