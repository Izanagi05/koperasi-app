import { useState, useEffect, useMemo, type FormEvent } from "react";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import {
  applyForPinjaman,
  payPinjamanInstallment,
  fetchJenisPinjaman,
  fetchPinjamanSaya,
  cancelPinjamanApplication,
} from "@/store/slices/pinjamanSlice";
import { fetchAnggota } from "@/store/slices/anggotaSlice";
import { fetchSimpanan } from "@/store/slices/simpananSlice";
import { fetchCashTransaksi, fetchKeuanganOverview } from "@/store/slices/keuanganSlice";
import { pengaturanApi, type PaymentQrisInfo } from "@/services/api/pengaturanApi";
import { StatCard } from "@/components/ui/StatCard";
import { Badge } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";
import { Modal } from "@/components/ui/Modal";
import DataTable from "@/components/common/DataTable";
import {
  IconPinjaman,
  IconShield,
  IconClock,
  IconCheck,
  IconPlus,
  IconCalendar,
  IconAlertCircle,
  IconDownload,
} from "@/components/ui/Icons";
import { COOPERATIVE_RULES } from "@/config/constants/rules";
import { useNotice } from "@/hooks/useNotice";
import { useLoading } from "@/context/LoadingContext";
import { MemberLoanSkeleton } from "@/components/ui/Skeleton";
import NoAnggotaProfile from "@/components/common/NoMemberProfile";

interface NormalizedInstallment {
  id: string;
  monthNumber: number;
  periodNumber: number;
  dueDate: string;
  amount: number;
  paidAmount: number;
  paidAt?: string;
  status: "UPCOMING" | "DUE" | "PAID";
  sisaTagihan: number;
}

export default function AnggotaPinjamanIndexPage() {
  const dispatch = useAppDispatch();
  const { withActionLoading } = useLoading();
  const currentPengguna = useAppSelector((state) => state.autentikasi.currentUser);
  const pinjamanLoading = useAppSelector((state) => state.pinjaman.loadingAll);
  const anggota = useAppSelector((state) => state.anggota.allItems);
  const myPinjaman = useAppSelector((state) => state.pinjaman.myItems);
  const allPinjaman = useAppSelector((state) => state.pinjaman.allItems);
  const jenisPinjamanList = useAppSelector((state) => state.pinjaman.jenisPinjamanItems);
  const simpananList = useAppSelector((state) => state.simpanan.allItems);

  // State informasi QRIS & rekening penampungan koperasi
  const [qrisInfo, setQrisInfo] = useState<PaymentQrisInfo | null>(null);

  // Muat data penting saat komponen dimount
  useEffect(() => {
    void dispatch(fetchJenisPinjaman());
    void dispatch(fetchPinjamanSaya({ force: true }));
    void dispatch(fetchAnggota({ force: true }));
    void dispatch(fetchSimpanan({ force: true }));

    // Ambil info rekening & QRIS koperasi untuk bantuan pembayaran angsuran
    pengaturanApi
      .getPembayaranQris()
      .then((data) => setQrisInfo(data))
      .catch(() => { });
  }, [dispatch]);

  const activeJenisList = useMemo(
    () =>
      Array.isArray(jenisPinjamanList)
        ? jenisPinjamanList.filter((j) => String(j.status || "").toLowerCase() === "aktif")
        : [],
    [jenisPinjamanList]
  );

  const [selectedJenisId, setSelectedJenisId] = useState<number | null>(null);

  const selectedJenis = useMemo(() => {
    if (selectedJenisId) {
      const match = activeJenisList.find(
        (j) => Number(j.id_jenis_pinjaman) === Number(selectedJenisId)
      );
      if (match) return match;
    }
    return activeJenisList[0] || null;
  }, [activeJenisList, selectedJenisId]);

  const minLoanAmount = selectedJenis
    ? Number(selectedJenis.minimal_pinjaman)
    : COOPERATIVE_RULES.MIN_LOAN_AMOUNT;
  const maxLoanAmount = selectedJenis
    ? Number(selectedJenis.maksimal_pinjaman)
    : COOPERATIVE_RULES.MAX_LOAN_AMOUNT;

  const availableTenors = useMemo(() => {
    if (!selectedJenis) return [3, 6, 9, 12];
    const minT = Number(selectedJenis.minimal_tenor) || 3;
    const maxT = Number(selectedJenis.maksimal_tenor) || 12;
    if (minT === maxT) return [minT];
    const step = maxT - minT >= 6 ? 3 : 1;
    const list: number[] = [];
    for (let t = minT; t <= maxT; t += step) {
      list.push(t);
    }
    if (!list.includes(maxT)) list.push(maxT);
    return list;
  }, [selectedJenis]);

  // Resolusi profil anggota yang sedang login
  const anggotaProfile = useMemo(() => {
    return anggota.find(
      (m: any) =>
        Number(m.userId ?? m.id_user) === Number(currentPengguna?.id) ||
        String(m.id ?? m.id_anggota) === String(currentPengguna?.memberId)
    );
  }, [anggota, currentPengguna]);

  const anggotaId =
    anggotaProfile?.id ??
    (anggotaProfile as any)?.id_anggota ??
    currentPengguna?.memberId ??
    "";

  // Filter seluruh pinjaman milik anggota yang sedang login secara tangguh
  const myLoanList = useMemo(() => {
    const list = myPinjaman.length > 0 ? myPinjaman : allPinjaman;
    return list.filter((l: any) => {
      const lMid = String(l.id_anggota ?? l.memberId ?? l.anggota?.id_anggota ?? "");
      const curMid = String(anggotaId);
      const userMid = String(currentPengguna?.memberId ?? currentPengguna?.id ?? "");
      return lMid === curMid || (userMid && lMid === userMid);
    });
  }, [myPinjaman, allPinjaman, anggotaId, currentPengguna]);

  // 1. Pinjaman yang sedang dalam proses pengajuan / persetujuan / antrean pencairan
  const pendingPinjaman = useMemo(() => {
    return myLoanList.filter((l: any) => {
      const st = String(l.status || "").toLowerCase();
      return ["diajukan", "disetujui", "submitted", "under_review", "approved"].includes(st);
    });
  }, [myLoanList]);

  // 2. Pinjaman yang sedang aktif berjalan
  const activePinjaman = useMemo(() => {
    return myLoanList.find((l: any) => {
      const st = String(l.status || "").toLowerCase();
      return ["aktif", "active", "extended", "macet"].includes(st);
    });
  }, [myLoanList]);

  // 3. Riwayat pinjaman selesai atau ditolak/batal
  const completedPinjaman = useMemo(() => {
    return myLoanList.filter((l: any) => {
      const st = String(l.status || "").toLowerCase();
      return ["lunas", "paid_off", "ditolak", "rejected", "dibatalkan", "cancelled"].includes(st);
    });
  }, [myLoanList]);

  // Normalisasi periode dari pinjaman aktif
  const normalizedPeriods = useMemo(() => {
    if (!activePinjaman) return [];
    if (Array.isArray(activePinjaman.periods) && activePinjaman.periods.length > 0) {
      return activePinjaman.periods;
    }
    const rawPeriode = (activePinjaman as any).periode;
    if (Array.isArray(rawPeriode) && rawPeriode.length > 0) {
      return rawPeriode.map((p: any, idx: number) => ({
        id: String(p.id_periode_pinjaman ?? idx + 1),
        periodNumber: p.nomor_periode ?? idx + 1,
        startDate: p.tanggal_mulai ?? "-",
        endDate: p.tanggal_selesai ?? "-",
        adminFee: Number(p.biaya_administrasi ?? 30_000),
        adminFeePaid: String(p.status_biaya_administrasi ?? "").toLowerCase() === "lunas",
        status: String(p.status ?? "aktif").toUpperCase(),
        notes: p.catatan ?? "",
      }));
    }
    return [];
  }, [activePinjaman]);

  // Normalisasi daftar angsuran dari pinjaman aktif
  const normalizedInstallments: NormalizedInstallment[] = useMemo(() => {
    if (!activePinjaman) return [];
    if (Array.isArray(activePinjaman.installments) && activePinjaman.installments.length > 0) {
      return activePinjaman.installments.map((ins: any, idx: number) => ({
        id: String(ins.id ?? ins.id_angsuran ?? idx + 1),
        monthNumber: Number(ins.monthNumber ?? ins.nomor_angsuran ?? idx + 1),
        periodNumber: Number(ins.periodNumber ?? 1),
        dueDate: ins.dueDate ?? ins.tanggal_jatuh_tempo ?? "-",
        amount: Number(ins.amount ?? ins.total_tagihan ?? ins.nominal_tagihan ?? 0),
        paidAmount: Number(ins.paidAmount ?? ins.jumlah_dibayar ?? 0),
        paidAt: ins.paidAt ?? ins.dibayar_pada ?? undefined,
        status: String(ins.status ?? "").toUpperCase() === "PAID" || String(ins.status ?? "").toLowerCase() === "lunas" ? "PAID" : "UPCOMING",
        sisaTagihan: Number(ins.sisaTagihan ?? ins.sisa_tagihan ?? (Number(ins.amount ?? ins.total_tagihan ?? 0) - Number(ins.paidAmount ?? ins.jumlah_dibayar ?? 0))),
      }));
    }

    const flatList: NormalizedInstallment[] = [];
    const periodeList = (activePinjaman as any).periode;
    if (Array.isArray(periodeList)) {
      periodeList.forEach((p: any) => {
        if (Array.isArray(p.angsuran)) {
          p.angsuran.forEach((ins: any) => {
            const totTagihan = Number(ins.total_tagihan ?? ins.nominal_tagihan ?? 0);
            const jmlDibayar = Number(ins.jumlah_dibayar ?? 0);
            const sisa = Number(ins.sisa_tagihan ?? Math.max(0, totTagihan - jmlDibayar));
            const isLunas = String(ins.status ?? "").toLowerCase() === "lunas" || sisa <= 0;

            flatList.push({
              id: String(ins.id_angsuran ?? ins.id),
              monthNumber: Number(ins.nomor_angsuran ?? flatList.length + 1),
              periodNumber: Number(p.nomor_periode ?? 1),
              dueDate: ins.tanggal_jatuh_tempo ?? "-",
              amount: totTagihan,
              paidAmount: jmlDibayar,
              paidAt: ins.dibayar_pada ?? undefined,
              status: isLunas ? "PAID" : "UPCOMING",
              sisaTagihan: sisa,
            });
          });
        }
      });
    }

    return flatList;
  }, [activePinjaman]);

  const [isApplyModalOpen, setIsApplyModalOpen] = useState(false);
  const [amount, setAmount] = useState<number>(5_000_000);
  const [tenor, setTenor] = useState<number>(6);
  const [purpose, setPurpose] = useState<string>("");
  const [installmentFilter, setInstallmentFilter] = useState<"ALL" | "UNPAID" | "PAID">("ALL");
  const [notice, notify] = useNotice();

  // State untuk modal bayar angsuran
  const [selectedInstallment, setSelectedInstallment] = useState<NormalizedInstallment | null>(null);
  const [isPayModalOpen, setIsPayModalOpen] = useState(false);
  const [payAmount, setPayAmount] = useState<number>(0);
  const [payMethod, setPayMethod] = useState<string>("TUNAI");
  const [payNotes, setPayNotes] = useState<string>("");

  // Sinkronkan nominal & tenor saat jenis pinjaman berubah
  useEffect(() => {
    if (selectedJenis) {
      if (amount < minLoanAmount || amount > maxLoanAmount) {
        setAmount(Math.min(maxLoanAmount, Math.max(minLoanAmount, 5_000_000)));
      }
      if (!availableTenors.includes(tenor)) {
        setTenor(availableTenors[0] || 6);
      }
    }
  }, [selectedJenis, minLoanAmount, maxLoanAmount, availableTenors]);

  // Helper status simpanan pokok untuk leveling
  const isVerifiedStatus = (status: string) => {
    const s = String(status || "").toLowerCase();
    return ["diterima", "terverifikasi", "confirmed", "verified", "accepted"].includes(s);
  };

  const isPendingStatus = (status: string) => {
    const s = String(status || "").toLowerCase();
    return ["menunggu", "pending", "pending_verifikasi"].includes(s);
  };

  let verifiedSpFromSimpanan = 0;
  let pendingSpFromSimpanan = 0;

  (Array.isArray(simpananList) ? simpananList : []).forEach((s: any) => {
    const sMemberId = String(s.memberId ?? s.id_anggota ?? "");
    const targetMid = String(anggotaId);
    const targetUid = String(currentPengguna?.memberId ?? currentPengguna?.id ?? "");
    const match = sMemberId === targetMid || (targetUid && sMemberId === targetUid);
    if (!match) return;

    const typeCode = String(
      s.simpanan?.jenis_simpanan?.kode ??
      s.simpanan?.jenisSimpanan?.kode ??
      s.tipe ??
      s.type ??
      s.jenis_simpanan ??
      ""
    ).toUpperCase();
    const isPokok = typeCode.includes("POKOK") || Number(s.id_jenis_simpanan) === 1;
    if (!isPokok) return;

    const amt = Number(s.amount ?? s.nominal ?? 0);
    const isTarik = String(s.jenis_transaksi ?? "setor").toLowerCase() === "tarik";

    if (isVerifiedStatus(s.status)) {
      verifiedSpFromSimpanan += isTarik ? -amt : amt;
    } else if (isPendingStatus(s.status) && !isTarik) {
      pendingSpFromSimpanan += amt;
    }
  });

  const totalSimpananPokok = Math.max(
    Number(currentPengguna?.anggota?.total_simpanan_pokok ?? 0),
    verifiedSpFromSimpanan
  );

  const memberLevel =
    currentPengguna?.anggota?.level_akses ??
    (totalSimpananPokok >= 1_000_000
      ? 3
      : totalSimpananPokok >= 500_000
        ? 2
        : totalSimpananPokok >= 100_000
          ? 1
          : 0);

  const isLoanLocked = memberLevel < 2; // Level 2 (SP >= Rp 500.000) membuka fasilitas pinjaman

  if (!anggotaId) return <NoAnggotaProfile />;

  const adminFeePerPeriod = selectedJenis
    ? Number(selectedJenis.biaya_administrasi ?? 30_000)
    : COOPERATIVE_RULES.LOAN_ADMIN_FEE;
  const periodMonths = selectedJenis
    ? Number(selectedJenis.periode_biaya_bulan ?? 3)
    : COOPERATIVE_RULES.LOAN_PERIOD_MONTHS;

  const numPeriods = Math.ceil(tenor / (periodMonths > 0 ? periodMonths : 3));
  const estAdminFees = numPeriods * adminFeePerPeriod;
  const estMonthly = tenor > 0 ? Math.round(amount / tenor) : 0;

  // Aksi pengajuan pinjaman
  const handleApply = async (e: FormEvent) => {
    e.preventDefault();

    if (isLoanLocked) {
      notify(
        "Pengajuan pinjaman memerlukan Simpanan Pokok minimal Rp 500.000 (Level 2).",
        "error"
      );
      return;
    }

    if (!purpose.trim()) return;
    if (!anggotaId) {
      notify("Profil anggota belum terhubung ke akun yang sedang login.", "error");
      return;
    }

    try {
      await withActionLoading(
        async () => {
          await dispatch(
            applyForPinjaman({
              id_jenis_pinjaman: selectedJenis?.id_jenis_pinjaman ? Number(selectedJenis.id_jenis_pinjaman) : undefined,
              principalAmount: amount,
              tenorMonths: tenor,
              purpose,
              memberId: String(anggotaId),
            }),
          ).unwrap();
          setIsApplyModalOpen(false);
          setPurpose("");
          void dispatch(fetchPinjamanSaya({ force: true }));
          return true;
        },
        {
          title: "Mengajukan Pinjaman",
          description: "Menyimpan data permohonan pinjaman dan menjadwalkan verifikasi...",
          icon: "cash",
          successMessage: "Pengajuan pinjaman berhasil dikirim! Menunggu persetujuan pengurus.",
        }
      );
      notify("Pengajuan pinjaman berhasil dikirim.");
    } catch (error: unknown) {
      notify(
        error instanceof Error ? error.message : "Pengajuan pinjaman gagal dikirim.",
        "error",
      );
    }
  };

  // Buka modal pembayaran angsuran
  const openPayModal = (ins: NormalizedInstallment) => {
    setSelectedInstallment(ins);
    setPayAmount(ins.sisaTagihan > 0 ? ins.sisaTagihan : ins.amount);
    setPayMethod("TUNAI");
    setPayNotes("");
    setIsPayModalOpen(true);
  };

  // Konfirmasi pembayaran angsuran
  const handleConfirmPayment = async (e: FormEvent) => {
    e.preventDefault();
    if (!selectedInstallment || !activePinjaman) return;

    const loanIdStr = String((activePinjaman as any).id_pinjaman ?? activePinjaman.id);

    try {
      await withActionLoading(
        async () => {
          await dispatch(
            payPinjamanInstallment({
              loanId: loanIdStr,
              installmentId: selectedInstallment.id,
              amount: payAmount,
              date: new Date().toISOString().slice(0, 10),
              method: payMethod,
              notes: payNotes,
            }),
          ).unwrap();
          setIsPayModalOpen(false);
          setSelectedInstallment(null);
          void dispatch(fetchPinjamanSaya({ force: true }));
          void dispatch(fetchCashTransaksi());
          void dispatch(fetchKeuanganOverview());
          return true;
        },
        {
          title: "Membayar Angsuran Pinjaman",
          description: "Membukukan pelunasan angsuran dan memperbarui sisa pokok pinjaman...",
          icon: "money",
          successMessage: "Pembayaran angsuran berhasil dicatat!",
        }
      );
      notify("Pembayaran angsuran berhasil dicatat.");
    } catch (error: unknown) {
      notify(
        error instanceof Error ? error.message : "Pembayaran angsuran gagal diproses.",
        "error",
      );
    }
  };

  // Batalkan pengajuan pinjaman
  const handleCancelApplication = async (loanId: string) => {
    if (!confirm("Apakah Anda yakin ingin membatalkan pengajuan pinjaman ini?")) return;

    try {
      await withActionLoading(
        async () => {
          await dispatch(cancelPinjamanApplication({ loanId })).unwrap();
          void dispatch(fetchPinjamanSaya({ force: true }));
          return true;
        },
        {
          title: "Membatalkan Pengajuan",
          description: "Memperbarui status pengajuan menjadi dibatalkan...",
          icon: "cash",
          successMessage: "Pengajuan pinjaman berhasil dibatalkan.",
        }
      );
      notify("Pengajuan pinjaman telah dibatalkan.");
    } catch (error: unknown) {
      notify(
        error instanceof Error ? error.message : "Gagal membatalkan pengajuan pinjaman.",
        "error"
      );
    }
  };

  const filteredInstallments = normalizedInstallments.filter((ins) => {
    if (installmentFilter === "UNPAID") return ins.status !== "PAID";
    if (installmentFilter === "PAID") return ins.status === "PAID";
    return true;
  });

  if (pinjamanLoading && (!myLoanList || myLoanList.length === 0)) {
    return <MemberLoanSkeleton />;
  }

  // Ringkasan nilai pinjaman aktif
  const activePrincipal = Number(
    (activePinjaman as any)?.jumlah_pokok_disetujui ??
    (activePinjaman as any)?.jumlah_pokok_pengajuan ??
    activePinjaman?.principalAmount ??
    0
  );
  const activeRemaining = Number(
    (activePinjaman as any)?.sisa_pinjaman ??
    activePinjaman?.remainingBalance ??
    0
  );
  const activePaid = Math.max(0, activePrincipal - activeRemaining);
  const activeTenor = Number(
    (activePinjaman as any)?.tenor_bulan_disetujui ??
    (activePinjaman as any)?.tenor_bulan_diajukan ??
    activePinjaman?.tenorMonths ??
    1
  );
  const activeMonthly = activeTenor > 0 ? Math.round(activePrincipal / activeTenor) : 0;
  const isExtended = String((activePinjaman as any)?.status || "").toLowerCase() === "extended";

  const hasAnyPending = pendingPinjaman.length > 0;

  return (
    <div className="space-y-6 sm:space-y-8">
      {notice}

      {/* Header */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-6 sm:p-7 rounded-2xl border border-[#DCE3DE] shadow-xs">
        <div>
          <h1 className="text-2xl sm:text-3xl font-extrabold text-[#17211C] tracking-tight">
            Fasilitas Pinjaman Anggota
          </h1>
          <p className="text-xs sm:text-sm text-[#526158] mt-0.5">
            Dukungan pembiayaan modal produktif dengan prinsip transparansi penuh dan tanpa denda bunga majemuk.
          </p>
        </div>

        <Button
          variant={isLoanLocked || !!activePinjaman || hasAnyPending ? "secondary" : "primary"}
          size="sm"
          onClick={() => {
            if (isLoanLocked) {
              notify(
                `Fasilitas pinjaman terkunci (Level ${memberLevel}). Pengajuan pinjaman memerlukan akumulasi Simpanan Pokok minimal Rp 500.000 (Level 2). Akumulasi Anda: Rp ${totalSimpananPokok.toLocaleString("id-ID")}.`,
                "error"
              );
              return;
            }
            if (activePinjaman) {
              notify("Anda masih memiliki pinjaman aktif yang sedang berjalan.", "error");
              return;
            }
            if (hasAnyPending) {
              notify("Anda memiliki pengajuan pinjaman yang sedang dalam proses verifikasi pengurus.", "error");
              return;
            }
            setIsApplyModalOpen(true);
          }}
          disabled={!!activePinjaman || hasAnyPending}
          className={`flex items-center justify-center gap-1.5 w-full sm:w-auto ${isLoanLocked || activePinjaman || hasAnyPending ? "opacity-80" : ""
            }`}
        >
          {isLoanLocked ? <IconShield size={16} /> : <IconPlus size={16} />}
          {activePinjaman
            ? "Pinjaman Masih Berjalan"
            : hasAnyPending
              ? "Pengajuan Sedang Diproses"
              : isLoanLocked
                ? "Pinjaman Terkunci (Perlu Level 2)"
                : "Ajukan Pinjaman Baru"}
        </Button>
      </div>

      {/* Lock Notice Banner if Level < 2 */}
      {isLoanLocked && (
        <div className="p-5 rounded-2xl bg-amber-50 border border-amber-200 text-amber-900 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 shadow-2xs">
          <div className="flex items-start gap-3.5">
            <div className="w-10 h-10 rounded-xl bg-amber-200 text-amber-800 flex items-center justify-center shrink-0">
              <IconShield size={20} />
            </div>
            <div>
              <h4 className="font-bold text-sm text-amber-900 flex flex-wrap items-center gap-2">
                <span>Fasilitas Pengajuan Pinjaman Terkunci (Status: Level {memberLevel})</span>
                {pendingSpFromSimpanan > 0 && (
                  <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full bg-amber-200 text-amber-900 font-bold text-[10px]">
                    <IconClock size={11} />
                    <span>Setoran SP Menunggu ACC</span>
                  </span>
                )}
              </h4>
              <p className="text-xs text-amber-800/90 mt-1 leading-relaxed max-w-3xl">
                Sesuai aturan operasional koperasi, pengajuan pinjaman hanya dapat diakses oleh anggota dengan akumulasi Simpanan Pokok sah minimal <strong>Rp 500.000 (Level 2)</strong>. Akumulasi Simpanan Pokok sah Anda saat ini: <strong>Rp {totalSimpananPokok.toLocaleString("id-ID")}</strong>.
                {pendingSpFromSimpanan > 0 ? (
                  <span className="flex items-start gap-1.5 mt-1 font-semibold text-amber-950">
                    <IconClock size={13} className="shrink-0 mt-0.5 text-amber-800" />
                    <span>
                      Anda memiliki setoran Simpanan Pokok sebesar <strong>Rp {pendingSpFromSimpanan.toLocaleString("id-ID")}</strong> yang sedang menunggu verifikasi Bendahara. Setelah disetujui, fasilitas pinjaman akan terbuka secara otomatis.
                    </span>
                  </span>
                ) : (
                  <span> Silakan lakukan setoran Simpanan Pokok untuk membuka fasilitas pinjaman ini.</span>
                )}
              </p>
            </div>
          </div>
          <Button
            variant="outline"
            size="sm"
            onClick={() => {
              window.location.href = "/anggota/simpanan";
            }}
            className="shrink-0 w-full sm:w-auto border-amber-300 text-amber-900 hover:bg-amber-100"
          >
            {pendingSpFromSimpanan > 0 ? "Pantau Status Setoran" : "Top Up Simpanan Pokok"}
          </Button>
        </div>
      )}

      {/* Reassurance Banner: Zero Penalty Rule */}
      <div className="p-5 sm:p-6 rounded-2xl bg-[#078559] text-white flex flex-col md:flex-row items-start md:items-center justify-between gap-4 shadow-xs">
        <div className="flex items-start gap-3.5">
          <div className="w-10 h-10 rounded-xl bg-emerald-800/80 text-emerald-200 flex items-center justify-center shrink-0">
            <IconShield size={22} />
          </div>
          <div>
            <h3 className="font-bold text-sm sm:text-base text-emerald-100 flex items-center gap-2">
              Prinsip Gotong Royong: Bebas Denda Keterlambatan & Bebas Bunga Majemuk
            </h3>
            <p className="text-xs text-emerald-200/90 leading-relaxed mt-1 max-w-3xl">
              Koperasi kami <strong>tidak pernah membebani anggota dengan bunga majemuk atau denda penalti</strong>. Pinjaman dikelola dalam siklus <strong>periode 3 bulan</strong> dengan biaya administrasi terjangkau <strong>Rp30.000 per periode</strong>. Jika pinjaman belum selesai, masa pembayaran cukup diperpanjang ke periode berikutnya secara transparan.
            </p>
          </div>
        </div>
      </div>

      {/* ============================================================== */}
      {/* SECTION 1: MONITORING PENGAJUAN PINJAMAN YANG SEDANG BERJALAN */}
      {/* ============================================================== */}
      {hasAnyPending && (
        <div className="space-y-4">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-extrabold text-[#17211C] flex items-center gap-2">
              <span>Status Pengajuan Pinjaman Anda</span>
              <span className="px-2.5 py-0.5 rounded-full bg-amber-100 text-amber-800 font-bold text-xs">
                {pendingPinjaman.length} Pengajuan Berjalan
              </span>
            </h2>
          </div>

          <div className="space-y-4">
            {pendingPinjaman.map((p: any) => {
              const pId = String(p.id_pinjaman ?? p.id);
              const pNo = p.nomor_pengajuan ?? p.loanNumber ?? `PJM-${pId}`;
              const pNominal = Number(p.jumlah_pokok_pengajuan ?? p.principalAmount ?? 0);
              const pTenor = Number(p.tenor_bulan_diajukan ?? p.tenorMonths ?? 0);
              const pTujuan = p.tujuan ?? p.purpose ?? "-";
              const pTanggal = p.tanggal_pengajuan ?? p.applicationDate ?? (p.created_at ? String(p.created_at).slice(0, 10) : "-");
              const pStatus = String(p.status || "").toLowerCase();
              const isDisetujui = pStatus === "disetujui" || pStatus === "approved";
              const isPenyetuju1 = !!p.id_penyetuju_satu || isDisetujui;
              const isPenyetuju2 = isDisetujui;

              return (
                <div
                  key={pId}
                  className="bg-white rounded-2xl border-2 border-emerald-500/40 p-6 sm:p-7 shadow-xs space-y-6"
                >
                  {/* Header Pengajuan */}
                  <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-4 border-b border-[#DCE3DE]">
                    <div>
                      <div className="flex items-center gap-2.5">
                        <span className="font-mono text-sm font-bold text-[#09A46E]">
                          {pNo}
                        </span>
                        <Badge
                          variant={isDisetujui ? "success" : "warning"}
                          size="sm"
                        >
                          {isDisetujui
                            ? "Disetujui — Dalam Antrean Pencairan"
                            : "Diajukan — Menunggu Peninjauan"}
                        </Badge>
                      </div>
                      <p className="text-xs text-[#526158] mt-1">
                        Diajukan pada tanggal: <strong>{pTanggal}</strong> • Produk: <strong>{p.jenis_pinjaman?.nama ?? p.jenisPinjaman?.nama ?? "Pinjaman Produktif Anggota"}</strong>
                      </p>
                    </div>

                    <div className="text-left sm:text-right">
                      <div className="text-xs text-[#7A857F]">Nominal Pengajuan</div>
                      <div className="text-xl font-mono font-extrabold text-[#17211C]">
                        Rp{pNominal.toLocaleString("id-ID")}
                      </div>
                      <div className="text-xs text-[#526158]">
                        Tenor {pTenor} Bulan (~Rp{Math.round(pNominal / Math.max(1, pTenor)).toLocaleString("id-ID")}/bln)
                      </div>
                    </div>
                  </div>

                  {/* Stepper Progres Verifikasi 4 Tahap */}
                  <div className="space-y-2">
                    <div className="text-xs font-bold text-[#17211C] uppercase tracking-wider">
                      Alur Proses Verifikasi & Pencairan:
                    </div>

                    <div className="grid grid-cols-1 sm:grid-cols-4 gap-3 pt-1">
                      {/* Step 1 */}
                      <div className="p-3.5 rounded-xl border border-emerald-300 bg-emerald-50/70 text-emerald-950 space-y-1">
                        <div className="flex items-center justify-between">
                          <span className="text-[10px] font-bold uppercase tracking-wider text-emerald-800">
                            Tahap 1
                          </span>
                          <span className="w-5 h-5 rounded-full bg-emerald-600 text-white flex items-center justify-center text-[10px] font-bold">
                            ✓
                          </span>
                        </div>
                        <div className="text-xs font-bold">Pengajuan Dikirim</div>
                        <div className="text-[11px] text-emerald-800 leading-tight">
                          Dokumen & formulir pengajuan pinjaman berhasil diterima sistem.
                        </div>
                      </div>

                      {/* Step 2 */}
                      <div
                        className={`p-3.5 rounded-xl border space-y-1 ${isPenyetuju1
                            ? "border-emerald-300 bg-emerald-50/70 text-emerald-950"
                            : "border-amber-300 bg-amber-50/70 text-amber-950"
                          }`}
                      >
                        <div className="flex items-center justify-between">
                          <span
                            className={`text-[10px] font-bold uppercase tracking-wider ${isPenyetuju1 ? "text-emerald-800" : "text-amber-800"
                              }`}
                          >
                            Tahap 2
                          </span>
                          <span
                            className={`w-5 h-5 rounded-full flex items-center justify-center text-[10px] font-bold ${isPenyetuju1
                                ? "bg-emerald-600 text-white"
                                : "bg-amber-500 text-white animate-pulse"
                              }`}
                          >
                            {isPenyetuju1 ? "✓" : "⏳"}
                          </span>
                        </div>
                        <div className="text-xs font-bold">Peninjauan Bendahara</div>
                        <div
                          className={`text-[11px] leading-tight ${isPenyetuju1 ? "text-emerald-800" : "text-amber-800"
                            }`}
                        >
                          {isPenyetuju1
                            ? "Analisis kapasitas & kelayakan dana telah disetujui."
                            : "Sedang dalam analisis kelayakan oleh Bendahara Koperasi."}
                        </div>
                      </div>

                      {/* Step 3 */}
                      <div
                        className={`p-3.5 rounded-xl border space-y-1 ${isPenyetuju2
                            ? "border-emerald-300 bg-emerald-50/70 text-emerald-950"
                            : isPenyetuju1
                              ? "border-amber-300 bg-amber-50/70 text-amber-950"
                              : "border-[#DCE3DE] bg-[#F8FAF7] text-[#7A857F]"
                          }`}
                      >
                        <div className="flex items-center justify-between">
                          <span className="text-[10px] font-bold uppercase tracking-wider">
                            Tahap 3
                          </span>
                          <span
                            className={`w-5 h-5 rounded-full flex items-center justify-center text-[10px] font-bold ${isPenyetuju2
                                ? "bg-emerald-600 text-white"
                                : isPenyetuju1
                                  ? "bg-amber-500 text-white animate-pulse"
                                  : "bg-[#DCE3DE] text-[#7A857F]"
                              }`}
                          >
                            {isPenyetuju2 ? "✓" : isPenyetuju1 ? "⏳" : "3"}
                          </span>
                        </div>
                        <div className="text-xs font-bold text-[#17211C]">Persetujuan Ketua</div>
                        <div className="text-[11px] leading-tight">
                          {isPenyetuju2
                            ? "Pengajuan pinjaman telah disetujui secara resmi oleh Ketua."
                            : isPenyetuju1
                              ? "Menunggu persetujuan akhir dari Ketua Koperasi."
                              : "Menunggu penyelesaian peninjauan tahap 1."}
                        </div>
                      </div>

                      {/* Step 4 */}
                      <div
                        className={`p-3.5 rounded-xl border space-y-1 ${isDisetujui
                            ? "border-blue-300 bg-blue-50/80 text-blue-950 ring-2 ring-blue-400/30"
                            : "border-[#DCE3DE] bg-[#F8FAF7] text-[#7A857F]"
                          }`}
                      >
                        <div className="flex items-center justify-between">
                          <span
                            className={`text-[10px] font-bold uppercase tracking-wider ${isDisetujui ? "text-blue-800" : ""
                              }`}
                          >
                            Tahap 4
                          </span>
                          <span
                            className={`w-5 h-5 rounded-full flex items-center justify-center text-[10px] font-bold ${isDisetujui
                                ? "bg-blue-600 text-white animate-bounce"
                                : "bg-[#DCE3DE] text-[#7A857F]"
                              }`}
                          >
                            {isDisetujui ? "💰" : "4"}
                          </span>
                        </div>
                        <div className="text-xs font-bold text-[#17211C]">Pencairan Dana Kas</div>
                        <div className="text-[11px] leading-tight">
                          {isDisetujui
                            ? "Menunggu proses transfer/penyerahan dana kas oleh Bendahara."
                            : "Pencairan kas akan diproses setelah persetujuan kedua rampung."}
                        </div>
                      </div>
                    </div>
                  </div>

                  {/* Keterangan Rencana & Aksi Batalkan */}
                  <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 pt-2 text-xs">
                    <div className="text-[#526158]">
                      <span className="font-semibold text-[#17211C]">Rencana Penggunaan:</span> {pTujuan}
                    </div>

                    {!isDisetujui && (
                      <Button
                        variant="ghost"
                        size="sm"
                        onClick={() => void handleCancelApplication(pId)}
                        className="text-rose-600 hover:text-rose-700 hover:bg-rose-50"
                      >
                        Batalkan Pengajuan
                      </Button>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* ============================================================== */}
      {/* SECTION 2: PINJAMAN AKTIF & JADWAL ANGSURAN                    */}
      {/* ============================================================== */}
      {activePinjaman ? (
        <div className="space-y-6">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-extrabold text-[#17211C]">
              Pinjaman Aktif Sedang Berjalan
            </h2>
            <Badge variant={isExtended ? "warning" : "success"}>
              {isExtended ? "Periode Diperpanjang" : "Status: Pinjaman Aktif"}
            </Badge>
          </div>

          {/* KPI Pinjaman Aktif */}
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            <StatCard
              label="Sisa Pokok Pinjaman"
              value={`Rp${activeRemaining.toLocaleString("id-ID")}`}
              subValue={`Dari total pokok Rp${activePrincipal.toLocaleString("id-ID")}`}
              variant="highlight"
              icon={<IconPinjaman size={20} />}
            />

            <StatCard
              label="Angsuran Bulanan"
              value={`Rp${activeMonthly.toLocaleString("id-ID")}`}
              subValue="Dihitung proporsional murni"
              icon={<IconCalendar size={20} />}
            />

            <StatCard
              label="Status Periode"
              value={isExtended ? "Perpanjangan" : "Periode Normal"}
              subValue={`Periode ke-${normalizedPeriods.length || 1} (Biaya: Rp30.000)`}
              icon={<IconClock size={20} />}
            />

            <StatCard
              label="Total Telah Dibayar"
              value={`Rp${activePaid.toLocaleString("id-ID")}`}
              subValue={`${Math.round((activePaid / Math.max(1, activePrincipal)) * 100)}% lunas`}
              icon={<IconCheck size={20} />}
            />
          </div>

          {/* Timeline Periode 3 Bulanan */}
          <div className="bg-white rounded-2xl p-6 border border-[#DCE3DE] shadow-xs">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 mb-4">
              <div>
                <h2 className="text-base font-bold text-[#17211C]">
                  Perjalanan Siklus Periode Pinjaman ({activePinjaman.loanNumber ?? (activePinjaman as any).nomor_pengajuan})
                </h2>
                <p className="text-xs text-[#526158]">
                  Setiap periode mencakup durasi 3 bulan dengan biaya administrasi Rp30.000 tanpa bunga majemuk.
                </p>
              </div>

              <Badge variant={isExtended ? "warning" : "success"}>
                {isExtended ? "Periode Diperpanjang" : "Periode Aktif"}
              </Badge>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 gap-4">
              {normalizedPeriods.map((p) => {
                const isCurrent = p.status === "ACTIVE";
                const isExt = p.status === "EXTENDED";

                return (
                  <div
                    key={p.id}
                    className={`rounded-xl p-4 border transition-all ${isCurrent
                        ? "border-[#09A46E] bg-emerald-50/40 shadow-xs ring-1 ring-[#09A46E]/20"
                        : isExt
                          ? "border-amber-300 bg-amber-50/40"
                          : "border-[#DCE3DE] bg-[#F8FAF7]"
                      }`}
                  >
                    <div className="flex items-center justify-between mb-2">
                      <span className="font-bold text-xs uppercase tracking-wider text-[#17211C]">
                        Periode {p.periodNumber}
                      </span>
                      <Badge
                        variant={isCurrent ? "success" : isExt ? "warning" : "neutral"}
                        size="sm"
                      >
                        {p.status === "ACTIVE"
                          ? "Sedang Berjalan"
                          : p.status === "EXTENDED"
                            ? "Diperpanjang"
                            : "Selesai"}
                      </Badge>
                    </div>

                    <div className="text-xs text-[#526158] space-y-1">
                      <div>
                        Mulai: <strong>{p.startDate}</strong>
                      </div>
                      <div>
                        Selesai: <strong>{p.endDate}</strong>
                      </div>
                      <div className="pt-2 border-t border-inherit/20 text-[#09A46E] font-semibold flex justify-between font-mono tabular-nums">
                        <span>Biaya Administrasi:</span>
                        <span>Rp{p.adminFee.toLocaleString("id-ID")}</span>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Tabel Jadwal Angsuran & Aksi Bayar */}
          <div className="bg-white rounded-2xl p-6 border border-[#DCE3DE] shadow-xs space-y-4">
            <div className="flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3">
              <div>
                <h2 className="text-base font-bold text-[#17211C]">
                  Jadwal Angsuran & Monitoring Cicilan
                </h2>
                <p className="text-xs text-[#526158]">
                  Pantau tanggal jatuh tempo dan lakukan pembayaran angsuran bulanan secara langsung.
                </p>
              </div>

              <div className="flex items-center gap-1 bg-[#F8FAF7] p-1 rounded-xl border border-[#DCE3DE] text-xs">
                <button
                  type="button"
                  onClick={() => setInstallmentFilter("ALL")}
                  className={`flex-1 sm:flex-none px-3 py-1 rounded-lg font-medium cursor-pointer transition-colors ${installmentFilter === "ALL"
                      ? "bg-white text-[#17211C] font-semibold shadow-xs"
                      : "text-[#526158] hover:text-[#17211C]"
                    }`}
                >
                  Semua ({normalizedInstallments.length})
                </button>

                <button
                  type="button"
                  onClick={() => setInstallmentFilter("UNPAID")}
                  className={`flex-1 sm:flex-none px-3 py-1 rounded-lg font-medium cursor-pointer transition-colors ${installmentFilter === "UNPAID"
                      ? "bg-white text-[#17211C] font-semibold shadow-xs"
                      : "text-[#526158] hover:text-[#17211C]"
                    }`}
                >
                  Belum Lunas
                </button>

                <button
                  type="button"
                  onClick={() => setInstallmentFilter("PAID")}
                  className={`flex-1 sm:flex-none px-3 py-1 rounded-lg font-medium cursor-pointer transition-colors ${installmentFilter === "PAID"
                      ? "bg-white text-[#17211C] font-semibold shadow-xs"
                      : "text-[#526158] hover:text-[#17211C]"
                    }`}
                >
                  Lunas
                </button>
              </div>
            </div>

            {/* Desktop Table View via DataTable */}
            <div className="hidden sm:block">
              <DataTable
                rows={filteredInstallments}
                columns={[
                  {
                    key: "monthNumber",
                    header: "Bulan Ke",
                    render: (ins) => (
                      <span className="font-semibold text-[#17211C]">
                        Bulan ke-{ins.monthNumber}
                      </span>
                    ),
                  },
                  {
                    key: "periodNumber",
                    header: "Periode",
                    render: (ins) => (
                      <span className="text-xs text-[#526158]">
                        Periode {ins.periodNumber}
                      </span>
                    ),
                  },
                  {
                    key: "dueDate",
                    header: "Jatuh Tempo",
                    render: (ins) => (
                      <span className="text-xs text-[#526158]">
                        {ins.dueDate}
                      </span>
                    ),
                  },
                  {
                    key: "amount",
                    header: "Nominal Tagihan",
                    render: (ins) => (
                      <div className="font-mono tabular-nums">
                        <div className="font-semibold text-[#17211C]">
                          Rp{ins.amount.toLocaleString("id-ID")}
                        </div>
                        {ins.paidAmount > 0 && ins.status !== "PAID" && (
                          <div className="text-[11px] text-emerald-700">
                            Terbayar: Rp{ins.paidAmount.toLocaleString("id-ID")} (Sisa: Rp{ins.sisaTagihan.toLocaleString("id-ID")})
                          </div>
                        )}
                      </div>
                    ),
                  },
                  {
                    key: "status",
                    header: "Status",
                    render: (ins) => {
                      const isPaid = ins.status === "PAID";
                      return (
                        <Badge
                          variant={isPaid ? "success" : "warning"}
                          size="sm"
                        >
                          {isPaid ? "Lunas" : "Belum Lunas"}
                        </Badge>
                      );
                    },
                  },
                  {
                    key: "aksi",
                    header: "Aksi",
                    align: "right",
                    render: (ins) => {
                      const isPaid = ins.status === "PAID";
                      return !isPaid ? (
                        <Button
                          variant="primary"
                          size="sm"
                          onClick={() => openPayModal(ins)}
                          className="flex items-center gap-1"
                        >
                          Bayar Angsuran
                        </Button>
                      ) : (
                        <span className="text-xs text-emerald-700 font-semibold inline-flex items-center gap-1">
                          <IconCheck size={14} />
                          Lunas
                        </span>
                      );
                    },
                  },
                ]}
                rowKey={(ins) => ins.id}
                pageSize={12}
                emptyTitle="Tidak Ada Jadwal Angsuran"
              />
            </div>

            {/* Mobile Card List View */}
            <div className="sm:hidden space-y-3">
              {filteredInstallments.map((ins) => {
                const isPaid = ins.status === "PAID";

                return (
                  <div
                    key={ins.id}
                    className="p-4 rounded-xl border border-[#DCE3DE] bg-[#F8FAF7]/80 space-y-2.5"
                  >
                    <div className="flex items-center justify-between">
                      <div>
                        <span className="font-bold text-sm text-[#17211C]">
                          Bulan ke-{ins.monthNumber}
                        </span>
                        <span className="text-xs text-[#7A857F] ml-2">
                          (Periode {ins.periodNumber})
                        </span>
                      </div>

                      <Badge
                        variant={isPaid ? "success" : "warning"}
                        size="sm"
                      >
                        {isPaid ? "Lunas" : "Belum Lunas"}
                      </Badge>
                    </div>

                    <div className="flex items-center justify-between text-xs pt-1 border-t border-[#DCE3DE]/60">
                      <span className="text-[#526158]">
                        Jatuh Tempo: {ins.dueDate}
                      </span>
                      <span className="font-mono font-bold text-sm text-[#17211C]">
                        Rp{ins.amount.toLocaleString("id-ID")}
                      </span>
                    </div>

                    {!isPaid ? (
                      <Button
                        variant="primary"
                        size="sm"
                        onClick={() => openPayModal(ins)}
                        className="w-full justify-center mt-1"
                      >
                        Bayar Angsuran Sekarang
                      </Button>
                    ) : (
                      <div className="text-center text-xs text-emerald-700 font-semibold py-1 bg-emerald-50 rounded-lg border border-emerald-200 flex items-center justify-center gap-1">
                        <IconCheck size={14} />
                        Angsuran Telah Lunas
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      ) : !hasAnyPending ? (
        /* Empty State: Belum memiliki pinjaman */
        <div className="bg-white rounded-2xl p-8 sm:p-12 text-center border border-[#DCE3DE] shadow-xs max-w-2xl mx-auto space-y-4">
          <div className="w-16 h-16 rounded-2xl bg-emerald-50 text-[#09A46E] flex items-center justify-center mx-auto shadow-2xs">
            <IconPinjaman size={32} />
          </div>

          <div>
            <h3 className="text-lg font-bold text-[#17211C]">
              Anda Belum Memiliki Pinjaman Aktif
            </h3>
            <p className="text-xs sm:text-sm text-[#526158] mt-1 max-w-md mx-auto leading-relaxed">
              Manfaatkan fasilitas pinjaman modal kerja koperasi dengan biaya administrasi terjangkau Rp30.000 per 3 bulan dan tanpa denda keterlambatan.
            </p>
          </div>

          <Button
            variant="primary"
            onClick={() => {
              if (isLoanLocked) {
                notify(
                  `Fasilitas pinjaman terkunci (Level ${memberLevel}). Pengajuan pinjaman memerlukan akumulasi Simpanan Pokok minimal Rp 500.000.`,
                  "error"
                );
                return;
              }
              setIsApplyModalOpen(true);
            }}
            className="flex items-center gap-1.5 mx-auto"
          >
            <IconPlus size={16} />
            Ajukan Pinjaman Sekarang
          </Button>
        </div>
      ) : null}

      {/* ============================================================== */}
      {/* SECTION 3: RIWAYAT PINJAMAN TERDAHULU                          */}
      {/* ============================================================== */}
      {completedPinjaman.length > 0 && (
        <div className="bg-white rounded-2xl p-6 border border-[#DCE3DE] shadow-xs space-y-4">
          <h2 className="text-base font-bold text-[#17211C]">
            Riwayat Pengajuan & Pinjaman Terdahulu
          </h2>

          <DataTable
            rows={completedPinjaman}
            columns={[
              {
                key: "loanNumber",
                header: "No. Pinjaman",
                render: (l: any) => (
                  <span className="font-mono text-xs text-[#09A46E] font-semibold">
                    {l.nomor_pengajuan ?? l.loanNumber ?? `PJM-${l.id_pinjaman ?? l.id}`}
                  </span>
                ),
              },
              {
                key: "purpose",
                header: "Keperluan",
                render: (l: any) => (
                  <span className="text-xs text-[#17211C]">
                    {l.tujuan ?? l.purpose ?? "-"}
                  </span>
                ),
              },
              {
                key: "principalAmount",
                header: "Pokok",
                render: (l: any) => {
                  const val = Number(
                    l.jumlah_pokok_disetujui ??
                    l.jumlah_pokok_pengajuan ??
                    l.principalAmount ??
                    0
                  );
                  return (
                    <span className="text-xs font-semibold font-mono tabular-nums">
                      Rp{val.toLocaleString("id-ID")}
                    </span>
                  );
                },
              },
              {
                key: "tenorMonths",
                header: "Tenor",
                render: (l: any) => {
                  const t = l.tenor_bulan_disetujui ?? l.tenor_bulan_diajukan ?? l.tenorMonths;
                  return <span className="text-xs text-[#526158]">{t} Bulan</span>;
                },
              },
              {
                key: "status",
                header: "Status",
                render: (l: any) => {
                  const st = String(l.status || "").toLowerCase();
                  const isLunas = st === "lunas" || st === "paid_off";
                  return (
                    <Badge
                      variant={isLunas ? "success" : "neutral"}
                      size="sm"
                    >
                      {isLunas
                        ? "Lunas Selesai"
                        : st === "ditolak" || st === "rejected"
                          ? "Ditolak"
                          : "Dibatalkan"}
                    </Badge>
                  );
                },
              },
            ]}
            rowKey={(l: any) => String(l.id_pinjaman ?? l.id)}
            pageSize={5}
            emptyTitle="Belum Ada Riwayat Pinjaman"
          />
        </div>
      )}

      {/* ============================================================== */}
      {/* MODAL 1: FORM PENGAJUAN PINJAMAN BARU                          */}
      {/* ============================================================== */}
      <Modal
        isOpen={isApplyModalOpen}
        onClose={() => setIsApplyModalOpen(false)}
        title="Form Pengajuan Pinjaman Modal Koperasi"
        subtitle="Simulasi cicilan dihitung otomatis secara transparan"
        maxWidth="lg"
      >
        <form onSubmit={handleApply} className="space-y-5">
          {activeJenisList.length > 0 && (
            <div>
              <label className="block text-xs font-semibold text-[#17211C] mb-1.5">
                Pilih Produk Pinjaman:
              </label>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                {activeJenisList.map((jp) => {
                  const isSelected =
                    (selectedJenis?.id_jenis_pinjaman ?? activeJenisList[0]?.id_jenis_pinjaman) ===
                    jp.id_jenis_pinjaman;
                  return (
                    <button
                      key={jp.id_jenis_pinjaman}
                      type="button"
                      onClick={() => {
                        setSelectedJenisId(jp.id_jenis_pinjaman);
                        setAmount(Number(jp.minimal_pinjaman));
                        setTenor(Number(jp.minimal_tenor) || 3);
                      }}
                      className={`p-2.5 rounded-xl border text-left cursor-pointer transition-all ${isSelected
                          ? "border-[#09A46E] bg-emerald-50 text-[#09A46E] font-bold shadow-xs"
                          : "border-[#DCE3DE] text-[#526158] hover:bg-[#F8FAF7]"
                        }`}
                    >
                      <div className="text-xs font-bold text-[#17211C]">{jp.nama}</div>
                      <div className="text-[10px] text-[#7A857F] mt-0.5">
                        Plafon: Rp{Number(jp.minimal_pinjaman).toLocaleString("id-ID")} - Rp{Number(jp.maksimal_pinjaman).toLocaleString("id-ID")}
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          <div>
            <div className="flex items-center justify-between mb-1">
              <label className="text-xs font-semibold text-[#17211C]">
                Nominal Pinjaman yang Diajukan (Rupiah):
              </label>
              <span className="text-[11px] text-[#09A46E] font-medium">
                Plafon: Rp{minLoanAmount.toLocaleString("id-ID")} - Rp{maxLoanAmount.toLocaleString("id-ID")}
              </span>
            </div>

            <div className="relative">
              <span className="absolute left-3 top-2.5 text-sm font-bold text-[#7A857F]">
                Rp
              </span>
              <input
                type="number"
                min={minLoanAmount}
                max={maxLoanAmount}
                step={500_000}
                value={amount}
                onChange={(e) => setAmount(Number(e.target.value))}
                className="w-full pl-10 pr-4 py-2.5 text-sm rounded-xl border border-[#DCE3DE] focus:border-[#09A46E] focus:outline-none font-bold font-mono tabular-nums"
                required
              />
            </div>
            <p className="text-[11px] text-[#7A857F] mt-1">
              Batas pinjaman produk: Rp{minLoanAmount.toLocaleString("id-ID")} s/d Rp{maxLoanAmount.toLocaleString("id-ID")}.
            </p>
          </div>

          <div>
            <label className="block text-xs font-semibold text-[#17211C] mb-1">
              Pilihan Jangka Waktu (Tenor):
            </label>
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
              {availableTenors.map((t) => (
                <button
                  key={t}
                  type="button"
                  onClick={() => setTenor(t)}
                  className={`py-2 px-3 rounded-xl text-xs font-medium border cursor-pointer transition-all ${tenor === t
                      ? "border-[#09A46E] bg-emerald-50 text-[#09A46E] font-bold shadow-xs"
                      : "border-[#DCE3DE] text-[#526158] hover:bg-stone-50"
                    }`}
                >
                  {t} Bulan
                </button>
              ))}
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold text-[#17211C] mb-1">
              Keperluan / Rencana Usaha:
            </label>
            <textarea
              rows={2}
              value={purpose}
              onChange={(e) => setPurpose(e.target.value)}
              placeholder="Contoh: Pembelian etalase baru dan bahan baku kedai makanan..."
              className="w-full px-3.5 py-2.5 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#09A46E] focus:outline-none resize-none"
              required
            />
          </div>

          {/* Kalkulasi Ringkasan */}
          <div className="p-4 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-2 text-xs">
            <div className="font-bold text-[#17211C] mb-1 border-b border-[#DCE3DE] pb-1.5 flex items-center justify-between">
              <span>Ringkasan Simulasi Pembayaran</span>
              <span className="text-[10px] text-emerald-800 font-normal">
                Bebas Bunga Majemuk
              </span>
            </div>

            <div className="flex justify-between text-[#526158]">
              <span>Angsuran Pokok per Bulan:</span>
              <span className="font-semibold font-mono tabular-nums text-[#17211C]">
                Rp{estMonthly.toLocaleString("id-ID")}
              </span>
            </div>

            <div className="flex justify-between text-[#526158]">
              <span>Jumlah Siklus Periode ({periodMonths} bulanan):</span>
              <span>{numPeriods} Periode</span>
            </div>

            <div className="flex justify-between text-[#526158]">
              <span>
                Total Biaya Administrasi ({numPeriods} x Rp{adminFeePerPeriod.toLocaleString("id-ID")}):
              </span>
              <span className="font-mono tabular-nums">
                Rp{estAdminFees.toLocaleString("id-ID")}
              </span>
            </div>

            <div className="border-t border-[#DCE3DE] pt-2 flex justify-between font-bold text-sm text-[#17211C]">
              <span>Total Estimasi Pengembalian:</span>
              <span className="text-[#09A46E] font-mono tabular-nums">
                Rp{(amount + estAdminFees).toLocaleString("id-ID")}
              </span>
            </div>
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <Button
              variant="secondary"
              size="sm"
              onClick={() => setIsApplyModalOpen(false)}
            >
              Batal
            </Button>
            <Button
              variant="primary"
              size="sm"
              type="submit"
            >
              Kirim Pengajuan
            </Button>
          </div>
        </form>
      </Modal>

      {/* ============================================================== */}
      {/* MODAL 2: PEMBAYARAN ANGSURAN INTERAKTIF                        */}
      {/* ============================================================== */}
      <Modal
        isOpen={isPayModalOpen}
        onClose={() => {
          setIsPayModalOpen(false);
          setSelectedInstallment(null);
        }}
        title={`Bayar Angsuran Bulan ke-${selectedInstallment?.monthNumber ?? 1}`}
        subtitle={`Nomor Pinjaman: ${activePinjaman?.loanNumber ?? (activePinjaman as any)?.nomor_pengajuan ?? "-"}`}
        maxWidth="md"
      >
        {selectedInstallment && (
          <form onSubmit={handleConfirmPayment} className="space-y-4 text-xs">
            {/* Info Rincian Angsuran */}
            <div className="p-4 rounded-xl bg-emerald-50/60 border border-emerald-200 space-y-1.5">
              <div className="flex justify-between text-[#526158]">
                <span>Jatuh Tempo:</span>
                <span className="font-bold text-[#17211C]">{selectedInstallment.dueDate}</span>
              </div>
              <div className="flex justify-between text-[#526158]">
                <span>Total Tagihan:</span>
                <span className="font-mono font-semibold text-[#17211C]">
                  Rp{selectedInstallment.amount.toLocaleString("id-ID")}
                </span>
              </div>
              <div className="flex justify-between text-emerald-900 font-bold border-t border-emerald-200/80 pt-1.5 text-sm">
                <span>Sisa Tagihan yang Harus Dibayar:</span>
                <span className="font-mono">
                  Rp{selectedInstallment.sisaTagihan.toLocaleString("id-ID")}
                </span>
              </div>
            </div>

            {/* Input Nominal Pembayaran */}
            <div>
              <label className="block font-semibold text-[#17211C] mb-1">
                Nominal yang Ingin Dibayarkan (Rp):
              </label>
              <div className="relative">
                <span className="absolute left-3 top-2.5 font-bold text-[#7A857F]">
                  Rp
                </span>
                <input
                  type="number"
                  min={1000}
                  max={selectedInstallment.sisaTagihan > 0 ? selectedInstallment.sisaTagihan : selectedInstallment.amount}
                  value={payAmount}
                  onChange={(e) => setPayAmount(Number(e.target.value))}
                  className="w-full pl-10 pr-3 py-2 text-sm rounded-xl border border-[#DCE3DE] font-bold font-mono focus:border-[#09A46E] focus:outline-none"
                  required
                />
              </div>
              <p className="text-[11px] text-[#7A857F] mt-1">
                Anda dapat membayar sebagian atau melunasi seluruh sisa tagihan angsuran ini.
              </p>
            </div>

            {/* Pilihan Metode Pembayaran */}
            <div>
              <label className="block font-semibold text-[#17211C] mb-1.5">
                Pilih Metode Pembayaran:
              </label>
              <div className="grid grid-cols-3 gap-2">
                {[
                  { id: "TUNAI", label: "Tunai di Kasir" },
                  { id: "TRANSFER", label: "Transfer Bank" },
                  { id: "QRIS", label: "QRIS Universal" },
                ].map((m) => (
                  <button
                    key={m.id}
                    type="button"
                    onClick={() => setPayMethod(m.id)}
                    className={`py-2 px-2.5 rounded-xl border text-center font-bold cursor-pointer transition-all ${payMethod === m.id
                        ? "border-[#09A46E] bg-emerald-50 text-[#09A46E] shadow-2xs"
                        : "border-[#DCE3DE] text-[#526158] hover:bg-[#F8FAF7]"
                      }`}
                  >
                    {m.label}
                  </button>
                ))}
              </div>
            </div>

            {/* Panduan Rekening Bank / QRIS Dinamis Koperasi */}
            {payMethod === "TRANSFER" && (
              <div className="p-3.5 rounded-xl bg-blue-50/70 border border-blue-200 text-blue-950 space-y-1">
                <div className="font-bold flex items-center gap-1.5 text-blue-900">
                  <IconAlertCircle size={14} />
                  Rekening Resmi Penampungan Koperasi:
                </div>
                <div className="text-xs pt-0.5 space-y-0.5">
                  <div>Bank: <strong>{qrisInfo?.nama_bank || "Bank Mandiri / BRI Koperasi"}</strong></div>
                  <div>No. Rekening: <strong className="font-mono text-sm">{qrisInfo?.nomor_rekening || "130-00-9876543-2"}</strong></div>
                  <div>Atas Nama: <strong>{qrisInfo?.atas_nama || "Koperasi Konsumen Sejahtera Bersama"}</strong></div>
                </div>
              </div>
            )}

            {payMethod === "QRIS" && (
              <div className="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-center space-y-2">
                <div className="font-bold text-xs text-emerald-950">
                  Scan QRIS Resmi Koperasi
                </div>
                {qrisInfo?.qris_image_url ? (
                  <div className="flex flex-col items-center gap-2">
                    <img
                      src={qrisInfo.qris_image_url}
                      alt="QRIS Koperasi"
                      className="w-44 h-44 object-contain rounded-lg border border-[#DCE3DE] bg-white p-1 shadow-2xs"
                    />
                    {qrisInfo.qris_download_url && (
                      <a
                        href={qrisInfo.qris_download_url}
                        target="_blank"
                        rel="noreferrer"
                        className="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-700 hover:text-emerald-800"
                      >
                        <IconDownload size={13} />
                        Unduh Gambar QRIS
                      </a>
                    )}
                  </div>
                ) : (
                  <p className="text-[11px] text-[#526158]">
                    Scan QRIS pada loket kasir atau simpan bukti transfer Anda.
                  </p>
                )}
              </div>
            )}

            {/* Catatan / Referensi */}
            <div>
              <label className="block font-semibold text-[#17211C] mb-1">
                Catatan / Nomor Referensi Transaksi (Opsional):
              </label>
              <input
                type="text"
                value={payNotes}
                onChange={(e) => setPayNotes(e.target.value)}
                placeholder="Contoh: No. Ref Bank 987123 / Kasir Loket A"
                className="w-full px-3 py-2 text-xs rounded-xl border border-[#DCE3DE] focus:border-[#09A46E] focus:outline-none"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2 border-t border-[#DCE3DE]">
              <Button
                variant="secondary"
                size="sm"
                onClick={() => {
                  setIsPayModalOpen(false);
                  setSelectedInstallment(null);
                }}
              >
                Batal
              </Button>
              <Button
                variant="primary"
                size="sm"
                type="submit"
                disabled={payAmount <= 0}
              >
                Konfirmasi Pembayaran (Rp{payAmount.toLocaleString("id-ID")})
              </Button>
            </div>
          </form>
        )}
      </Modal>
    </div>
  );
}
