import { useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { KeyRound } from "lucide-react";
import { ROUTES } from "@/config/routes";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { deleteAnggota, fetchAnggota } from "@/store/slices/anggotaSlice";
import { fetchSimpanan } from "@/store/slices/simpananSlice";
import { fetchCashTransaksi, fetchKeuanganOverview } from "@/store/slices/keuanganSlice";
import { Button } from "@/components/ui/Button";
import { EmptyState } from "@/components/ui/EmptyState";
import { StatCard } from "@/components/ui/StatCard";
import PageHeader, { Card } from "@/components/common/PageHeader";
import AnggotaStatusBadge from "@/components/members/MemberStatusBadge";
import AnggotaDocuments from "@/components/members/MemberDocuments";
import AnggotaTimeline from "@/components/members/MemberTimeline";
import ProfileFormModal from "@/components/members/ProfileFormModal";
import MemberAccountModal from "@/components/members/MemberAccountModal";
import { useAnggotaFlow } from "@/components/members/useMemberFlow";
import { useNotice } from "@/hooks/useNotice";
import { fmtDate, rp } from "@/utils/format";
import { matchesPublicId, toPublicId } from "@/utils/identifier";

export default function AdminKeanggotaanDetailPage() {
  const { id } = useParams();
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const currentUser = useAppSelector((state) => state.autentikasi.currentUser);
  const pinjaman = useAppSelector((state) => state.pinjaman.allItems);
  const simpanan = useAppSelector((state) => state.simpanan.allItems);
  const { anggota, canVerify } = useAnggotaFlow();
  const [notice, notify] = useNotice();
  const [edit, setEdit] = useState(false);
  const [openAccountModal, setOpenAccountModal] = useState(false);

  const roleStr = String(currentUser?.role || "").toLowerCase();
  const canDeleteMember = ["admin", "ketua", "bendahara", "sekretaris"].includes(roleStr);
  const canManageAccount = ["admin", "ketua", "sekretaris"].includes(roleStr);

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
  const memberPublicSlug = toPublicId(memberIdStr, m.nomor_anggota || m.memberNumber);
  const anggotaSimpanan = simpanan.filter(
    (entry: any) =>
      String(entry.id_anggota ?? entry.memberId ?? entry.simpanan?.id_anggota) === memberIdStr &&
      !["ditolak", "rejected", "menunggu", "pending"].includes(String(entry.status || "").toLowerCase()),
  );
  const netEntry = (entry: any) => {
    const val = Number(entry.nominal ?? entry.amount ?? 0);
    return String(entry.jenis_transaksi || "setor").toLowerCase() === "tarik" ? -val : val;
  };
  const getTypeCode = (entry: any) =>
    String(entry.simpanan?.jenis_simpanan?.kode ?? entry.type ?? "").toUpperCase();

  const sv = {
    pokok: Math.max(0, anggotaSimpanan.filter((entry) => getTypeCode(entry) === "POKOK").reduce((sum, entry) => sum + netEntry(entry), 0)),
    wajib: Math.max(0, anggotaSimpanan.filter((entry) => getTypeCode(entry) === "WAJIB").reduce((sum, entry) => sum + netEntry(entry), 0)),
  };
  const totalSimpanan = Number(m.grand_total_simpanan ?? (sv.pokok + sv.wajib));
  const myPinjaman = pinjaman.filter((l: any) => String(l.id_anggota ?? l.memberId) === memberIdStr);

  const handleKeluarkanAnggota = async () => {
    const alasan = window.prompt(
      `Keluarkan anggota ${m.nama_lengkap || m.fullName} dan kembalikan seluruh saldo simpanan (${rp(totalSimpanan)})?\nMasukkan alasan keluar:`,
      "Pengunduran diri anggota & pencairan penuh simpanan",
    );
    if (alasan === null) return;
    try {
      await dispatch(
        deleteAnggota({
          memberId: memberIdStr,
          alasan: alasan.trim() || "Pengunduran diri anggota",
          metode_pembayaran: "tunai",
        }),
      ).unwrap();
      void dispatch(fetchAnggota({ force: true }));
      void dispatch(fetchSimpanan({ force: true }));
      void dispatch(fetchCashTransaksi());
      void dispatch(fetchKeuanganOverview());
      navigate(ROUTES.admin.keanggotaan.root);
    } catch (err: any) {
      notify(typeof err === "string" ? err : err?.message || "Gagal mengeluarkan anggota.", "error");
    }
  };

  const linkedUser = (m as any).pengguna || (m as any).user;

  const info: Array<[string, string]> = [
    ["No. Anggota", m.memberNumber || m.nomor_anggota || "-"],
    ["NIK", m.nik || "-"],
    ["Tempat/Tgl Lahir", `${m.birthPlace || m.tempat_lahir || "-"}, ${fmtDate(m.birthDate || m.tanggal_lahir || undefined)}`],
    ["Pekerjaan", m.occupation || m.pekerjaan || "-"],
    ["Email Login", linkedUser?.email || m.email || "-"],
    ["Status Akun Login", linkedUser ? (String(linkedUser.status).toLowerCase() === "aktif" ? "Aktif" : "Nonaktif") : "Aktif"],
    ["Telepon", m.phone || m.nomor_telepon || "-"],
    ["Alamat", m.address || m.alamat || "-"],
    ["Tanggal Daftar", fmtDate(m.registrationDate || m.created_at || undefined)],
    ["Diverifikasi", m.verifiedAt ? `${fmtDate(m.verifiedAt)} oleh ${m.verifiedBy || "-"}` : "-"],
    ["Diaktifkan", fmtDate(m.activatedAt || m.diaktifkan_pada || undefined)],
    ["No. Kuitansi Simp. Pokok", m.simpananPokokReceiptNumber ?? "-"],
  ];

  return (
    <div className="space-y-6">
      <PageHeader
        title={m.fullName || m.nama_lengkap || m.name || "-"}
        description={`${m.memberNumber || m.nomor_anggota || "-"}`}
        actions={
          <>
            <Link to={ROUTES.admin.keanggotaan.root} className="text-xs font-semibold text-[#526158] hover:text-[#17211C]">← Daftar</Link>
            <AnggotaStatusBadge status={(m.status_keanggotaan || m.status || "aktif") as any} />
            {canManageAccount && (
              <Button
                size="sm"
                variant="outline"
                onClick={() => setOpenAccountModal(true)}
                className="flex items-center gap-1.5"
              >
                <KeyRound size={14} />
                Kelola Akun & Password
              </Button>
            )}
            {canVerify && <Button size="sm" variant="secondary" onClick={() => setEdit(true)}>Ubah Biodata</Button>}
            {canDeleteMember && String(m.status_keanggotaan || m.status).toLowerCase() !== "keluar" && (
              <Button size="sm" variant="danger" onClick={handleKeluarkanAnggota}>
                Keluarkan & Kembalikan Simpanan
              </Button>
            )}
          </>
        }
      />
      {notice}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4"><StatCard label="Simpanan Pokok" value={rp(sv.pokok)} /><StatCard label="Simpanan Wajib" value={rp(sv.wajib)} /><StatCard label="Total Simpanan" value={rp(totalSimpanan)} variant="highlight" /><StatCard label="Pinjaman" value={myPinjaman.length} subValue={rp(myPinjaman.filter((l: any) => ["ACTIVE", "EXTENDED", "aktif"].includes(String(l.status))).reduce((s, l: any) => s + Number(l.sisa_pinjaman ?? l.remainingBalance ?? 0), 0)) + " sisa"} /></div>
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <Card title="Biodata & Informasi Akun" className="lg:col-span-2"><div className="grid grid-cols-1 sm:grid-cols-2 gap-x-6 gap-y-3 text-xs">{info.map(([k, v]) => (<div key={k}><div className="text-[11px] text-[#7A857F] uppercase font-semibold">{k}</div><div className="font-semibold text-[#17211C]">{v}</div></div>))}</div></Card>
        <Card title="Riwayat Status"><AnggotaTimeline anggotaId={memberIdStr} /></Card>
      </div>
      <Card title="Dokumen" actions={<Link to={ROUTES.admin.keanggotaan.dokumen.replace(":id", memberPublicSlug)} className="text-xs font-semibold text-[#09A46E] hover:underline">Halaman dokumen →</Link>}><AnggotaDocuments anggotaId={memberIdStr} canVerify={canVerify} onNotify={notify} /></Card>
      <ProfileFormModal isOpen={edit} onClose={() => setEdit(false)} anggota={m} onSaved={() => notify("Biodata diperbarui.")} />
      <MemberAccountModal
        isOpen={openAccountModal}
        anggota={m}
        onClose={() => setOpenAccountModal(false)}
        onSuccess={(msg) => notify(msg)}
        onError={(err) => notify(err, "error")}
      />
    </div>
  );
}
