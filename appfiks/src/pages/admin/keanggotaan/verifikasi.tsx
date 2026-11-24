import { Link } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import { Button } from "@/components/ui/Button";
import PageHeader, { Card } from "@/components/common/PageHeader";
import AnggotaDocuments from "@/components/members/MemberDocuments";
import { useAnggotaFlow } from "@/components/members/useMemberFlow";
import { useNotice } from "@/hooks/useNotice";
import { EmptyState } from "@/components/ui/EmptyState";

export default function AdminKeanggotaanVerifikasiPage() {
  const { anggota, verify, canVerify } = useAnggotaFlow();
  const [notice, notify] = useNotice();
  const queue = anggota.filter((m) => {
    const status = String(m.status_keanggotaan || m.status || "").toLowerCase();
    return status === "menunggu_verifikasi" || status === "pending_verification";
  });

  const approve = async (anggotaId: string, fullName: string) => {
    try {
      await verify(anggotaId);
      notify(`Berkas ${fullName} berhasil diverifikasi; menunggu simpanan pokok.`);
    } catch (error: unknown) {
      notify(
        error instanceof Error ? error.message : "Verifikasi anggota gagal diproses.",
        "error",
      );
    }
  };

  return (
    <div className="space-y-6">
      <PageHeader title="Verifikasi Keanggotaan" description="Sekretaris mencocokkan dokumen fisik dengan data sistem. Verifikasi disetujui hanya jika semua dokumen unggahan berstatus Diterima." />
      {notice}
      {queue.length === 0 ? <EmptyState title="Antrean Verifikasi Kosong" description="Tidak ada calon anggota yang menunggu verifikasi berkas." /> : queue.map((m) => {
        const anggotaId = String(m.id_anggota ?? m.id);
        const nama = m.fullName || m.nama_lengkap || "-";
        const regNo = m.nomor_register || m.nomor_anggota || m.memberNumber || "-";
        return (
          <Card key={anggotaId} title={nama} description={`${regNo} • NIK ${m.nik || "-"} • ${m.phone || m.nomor_telepon || "-"}`} actions={<Link to={ROUTES.admin.keanggotaan.detail.replace(":id", anggotaId)} className="text-xs font-semibold text-[#09A46E] hover:underline">Lihat profil →</Link>}>
            <AnggotaDocuments anggotaId={anggotaId} canVerify={canVerify} onNotify={notify} />
            {canVerify && <div className="flex justify-end gap-2 pt-2 border-t border-[#F0F3EF]"><Button size="sm" onClick={() => void approve(anggotaId, nama)}>Setujui Verifikasi</Button></div>}
          </Card>
        );
      })}
    </div>
  );
}
