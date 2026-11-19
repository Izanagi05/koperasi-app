import { useEffect, useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import { CalendarCheck, CheckCircle2, Receipt } from "lucide-react";
import { ROUTES } from "@/config/routes";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { payPinjamanInstallment, fetchPinjaman } from "@/store/slices/pinjamanSlice";
import {
  fetchCashTransaksi,
  fetchKeuanganOverview,
} from "@/store/slices/keuanganSlice";
import { apiRequest } from "@/services/api/client";
import { StatCard } from "@/components/ui/StatCard";
import { Badge } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";
import { Modal } from "@/components/ui/Modal";
import { BaseTable, type BaseTableColumn, type BaseTableFilter } from "@/components/ui/BaseTable";
import PageHeader from "@/components/common/PageHeader";
import { Field, MoneyInput, SelectInput, TextInput } from "@/components/common/Field";
import { useNotice } from "@/hooks/useNotice";
import { useLoading } from "@/context/LoadingContext";
import { fmtDate, rp } from "@/utils/format";
import { matchesPublicId, toPublicId } from "@/utils/identifier";

interface NormalizedInstallmentRow {
  id: string;
  installmentId: string;
  loanId: string;
  loanNumber: string;
  memberName: string;
  memberNumber: string;
  periodNumber: number;
  monthNumber: number;
  dueDate: string;
  totalBill: number;
  paidAmount: number;
  remainingBill: number;
  status: "PAID" | "DUE" | "UPCOMING";
  rawStatus: string;
  isNextPayable: boolean;
}

interface NormalizedPaymentRow {
  id: string;
  receiptNumber: string;
  paymentDate: string;
  loanId: string;
  loanNumber: string;
  memberName: string;
  componentLabel: string;
  isAdminFee: boolean;
  paymentMethod: string;
  amount: number;
  recordedBy: string;
  notes: string;
}

export default function AdminPinjamanAngsuranPage({
  openDetailId,
  returnTo,
  defaultMainTab = "INSTALLMENTS",
}: {
  openDetailId?: string;
  returnTo?: string;
  defaultMainTab?: "INSTALLMENTS" | "PAYMENTS";
}) {
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const { withActionLoading } = useLoading();

  const currentUser = useAppSelector((state) => state.autentikasi.currentUser);
  const pinjamanList = useAppSelector((state) => state.pinjaman.allItems);
  const pinjamanLoading = useAppSelector((state) => state.pinjaman.loadingAll);
  const cashTransaksi = useAppSelector((state) => state.keuangan.cashTransactions);

  const [notice, notify] = useNotice();
  const [mainTab, setMainTab] = useState<"INSTALLMENTS" | "PAYMENTS">(
    openDetailId ? "PAYMENTS" : defaultMainTab,
  );

  // Data pembayaran langsung dari endpoint /pembayaran-pinjaman/query
  const [apiPayments, setApiPayments] = useState<any[]>([]);
  const [loadingPayments, setLoadingPayments] = useState(false);

  // State Modal Catat Pembayaran Angsuran
  const [payTarget, setPayTarget] = useState<NormalizedInstallmentRow | null>(null);
  const [payAmount, setPayAmount] = useState<number>(0);
  const [payDate, setPayDate] = useState<string>(new Date().toISOString().slice(0, 10));
  const [payMethod, setPayMethod] = useState<string>("tunai");
  const [payNotes, setPayNotes] = useState<string>("");

  // State Modal Detail Kwitansi Pembayaran
  const [selectedPayment, setSelectedPayment] = useState<NormalizedPaymentRow | null>(null);

  const roleStr = String(currentUser?.role || "").toLowerCase();
  const canRecordPayment = ["admin", "ketua", "bendahara"].includes(roleStr);

  const loadPaymentsFromApi = async () => {
    setLoadingPayments(true);
    try {
      const res = await apiRequest<any>("/pembayaran-pinjaman/query", {
        method: "POST",
        body: { all: true },
      });
      const list = Array.isArray(res?.data?.data)
        ? res.data.data
        : Array.isArray(res?.data)
          ? res.data
          : [];
      setApiPayments(list);
    } catch {
      // Fallback ke relasi pinjaman.pembayaran & cashTransactions
    } finally {
      setLoadingPayments(false);
    }
  };

  useEffect(() => {
    void dispatch(fetchPinjaman());
    void dispatch(fetchCashTransaksi());
    void loadPaymentsFromApi();
  }, [dispatch]);

  const handleRefresh = async () => {
    await Promise.all([
      dispatch(fetchPinjaman()),
      dispatch(fetchCashTransaksi()),
      loadPaymentsFromApi(),
    ]);
  };

  const today = new Date().toISOString().slice(0, 10);

  // 1. Normalisasi Jadwal Angsuran dari Pinjaman Aktif (mendukung struktur BE periode.angsuran maupun FE installments)
  const installmentRows = useMemo<NormalizedInstallmentRow[]>(() => {
    const list: NormalizedInstallmentRow[] = [];
    const safeLoans = Array.isArray(pinjamanList) ? pinjamanList : [];

    safeLoans.forEach((rawLoan: any) => {
      const loanStatus = String(rawLoan.status || "").toLowerCase();
      if (!["aktif", "active", "extended", "macet"].includes(loanStatus)) {
        return;
      }

      const loanId = String(rawLoan.id_pinjaman ?? rawLoan.id ?? "");
      const loanNumber = String(
        rawLoan.nomor_pengajuan ?? rawLoan.loanNumber ?? `PJM-${loanId}`,
      );
      const memberName = String(
        rawLoan.anggota?.nama_lengkap ?? rawLoan.memberName ?? `Anggota #${rawLoan.id_anggota ?? ""}`,
      );
      const memberNumber = String(
        rawLoan.anggota?.nomor_anggota ?? rawLoan.memberNumber ?? "",
      );

      // Kumpulkan angsuran dari relasi periode.angsuran (BE) atau installments (FE)
      const rawInstallments: Array<{ inst: any; periodNum: number }> = [];

      if (Array.isArray(rawLoan.periode) && rawLoan.periode.length > 0) {
        rawLoan.periode.forEach((per: any) => {
          const pNum = Number(per.nomor_periode ?? per.periodNumber ?? 1);
          if (Array.isArray(per.angsuran)) {
            per.angsuran.forEach((ang: any) => {
              rawInstallments.push({ inst: ang, periodNum: pNum });
            });
          }
        });
      }

      if (rawInstallments.length === 0 && Array.isArray(rawLoan.installments)) {
        rawLoan.installments.forEach((inst: any) => {
          rawInstallments.push({
            inst,
            periodNum: Number(inst.periodNumber ?? 1),
          });
        });
      }

      // Urutkan berdasarkan nomor angsuran / jatuh tempo
      rawInstallments.sort((a, b) => {
        const mA = Number(a.inst.nomor_angsuran ?? a.inst.monthNumber ?? 0);
        const mB = Number(b.inst.nomor_angsuran ?? b.inst.monthNumber ?? 0);
        return mA - mB;
      });

      let foundFirstUnpaid = false;

      rawInstallments.forEach(({ inst, periodNum }, idx) => {
        const instId = String(inst.id_angsuran ?? inst.id ?? `${loanId}-${idx + 1}`);
        const monthNum = Number(inst.nomor_angsuran ?? inst.monthNumber ?? idx + 1);
        const dueDate = String(inst.tanggal_jatuh_tempo ?? inst.dueDate ?? "").slice(0, 10);
        const totalBill = Number(inst.total_tagihan ?? inst.jumlah_pokok ?? inst.amount ?? 0);
        const paidAmount = Number(inst.jumlah_dibayar ?? inst.paidAmount ?? 0);
        const remainingBill =
          inst.sisa_tagihan !== undefined
            ? Number(inst.sisa_tagihan)
            : Math.max(0, totalBill - paidAmount);

        const rawSt = String(inst.status || "").toLowerCase();
        const isPaid = rawSt === "lunas" || rawSt === "paid" || (totalBill > 0 && remainingBill <= 0);
        const isDue = !isPaid && Boolean(dueDate && dueDate <= today);
        const normStatus: "PAID" | "DUE" | "UPCOMING" = isPaid
          ? "PAID"
          : isDue
            ? "DUE"
            : "UPCOMING";

        const isNextPayable = !isPaid && !foundFirstUnpaid;
        if (!isPaid && !foundFirstUnpaid) {
          foundFirstUnpaid = true;
        }

        list.push({
          id: `${loanId}_${instId}`,
          installmentId: instId,
          loanId,
          loanNumber,
          memberName,
          memberNumber,
          periodNumber: periodNum,
          monthNumber: monthNum,
          dueDate,
          totalBill,
          paidAmount,
          remainingBill: isPaid ? 0 : remainingBill || totalBill,
          status: normStatus,
          rawStatus: rawSt || normStatus,
          isNextPayable,
        });
      });
    });

    return list.sort((a, b) => a.dueDate.localeCompare(b.dueDate));
  }, [pinjamanList, today]);

  // 2. Normalisasi Riwayat Pembayaran & Kwitansi
  const paymentRows = useMemo<NormalizedPaymentRow[]>(() => {
    const map = new Map<string, NormalizedPaymentRow>();
    const safeLoans = Array.isArray(pinjamanList) ? pinjamanList : [];

    const findLoan = (idPinjaman: any) =>
      safeLoans.find(
        (l: any) => String(l.id_pinjaman ?? l.id) === String(idPinjaman),
      );

    // A. Dari API /pembayaran-pinjaman
    apiPayments.forEach((p: any) => {
      const id = String(p.id_pembayaran_pinjaman ?? p.id ?? "");
      if (!id) return;
      const loanObj = p.pinjaman || findLoan(p.id_pinjaman);
      const receipt = String(p.nomor_kwitansi ?? p.referenceNumber ?? `KW-${id}`);
      map.set(`API-${id}`, {
        id: `API-${id}`,
        receiptNumber: receipt,
        paymentDate: String(p.tanggal_pembayaran ?? p.date ?? "").slice(0, 10),
        loanId: String(p.id_pinjaman ?? loanObj?.id_pinjaman ?? loanObj?.id ?? ""),
        loanNumber: String(loanObj?.nomor_pengajuan ?? loanObj?.loanNumber ?? "-"),
        memberName: String(
          loanObj?.anggota?.nama_lengkap ?? loanObj?.memberName ?? "-",
        ),
        componentLabel: "Angsuran Pinjaman",
        isAdminFee: false,
        paymentMethod: String(p.metode_pembayaran ?? "TUNAI").toUpperCase(),
        amount: Number(p.nominal ?? p.amount ?? 0),
        recordedBy: p.dicatat_oleh ? `Petugas #${p.dicatat_oleh}` : "Bendahara",
        notes: String(p.catatan ?? "Pembayaran angsuran pinjaman"),
      });
    });

    // B. Dari relasi pinjaman.pembayaran (jika ada yang belum masuk apiPayments)
    safeLoans.forEach((l: any) => {
      if (!Array.isArray(l.pembayaran)) return;
      l.pembayaran.forEach((p: any) => {
        const id = String(p.id_pembayaran_pinjaman ?? p.id ?? "");
        if (!id || map.has(`API-${id}`)) return;
        const receipt = String(p.nomor_kwitansi ?? `KW-${id}`);
        map.set(`API-${id}`, {
          id: `API-${id}`,
          receiptNumber: receipt,
          paymentDate: String(p.tanggal_pembayaran ?? "").slice(0, 10),
          loanId: String(l.id_pinjaman ?? l.id ?? ""),
          loanNumber: String(l.nomor_pengajuan ?? l.loanNumber ?? "-"),
          memberName: String(l.anggota?.nama_lengkap ?? l.memberName ?? "-"),
          componentLabel: "Angsuran Pinjaman",
          isAdminFee: false,
          paymentMethod: String(p.metode_pembayaran ?? "TUNAI").toUpperCase(),
          amount: Number(p.nominal ?? 0),
          recordedBy: p.dicatat_oleh ? `Petugas #${p.dicatat_oleh}` : "Bendahara",
          notes: String(p.catatan ?? "Pembayaran angsuran pinjaman"),
        });
      });
    });

    // C. Dari cashTransactions (PEMBAYARAN_CICILAN / BIAYA_ADMIN_PINJAMAN)
    const safeCash = Array.isArray(cashTransaksi) ? cashTransaksi : [];
    safeCash
      .filter(
        (c) =>
          c.category === "PEMBAYARAN_CICILAN" ||
          c.category === "BIAYA_ADMIN_PINJAMAN",
      )
      .forEach((c) => {
        const alreadyExists = Array.from(map.values()).some(
          (existing) =>
            existing.receiptNumber === c.referenceNumber ||
            (existing.paymentDate === c.date && existing.amount === c.amount),
        );
        if (alreadyExists) return;

        const loanObj: any = findLoan(c.relatedId);
        const isAdminFee = c.category === "BIAYA_ADMIN_PINJAMAN";
        map.set(`CASH-${c.id}`, {
          id: `CASH-${c.id}`,
          receiptNumber: c.referenceNumber || `TRX-${c.id}`,
          paymentDate: String(c.date || "").slice(0, 10),
          loanId: String(c.relatedId ?? loanObj?.id_pinjaman ?? loanObj?.id ?? ""),
          loanNumber: String(loanObj?.nomor_pengajuan ?? loanObj?.loanNumber ?? "-"),
          memberName: String(
            loanObj?.anggota?.nama_lengkap ?? loanObj?.memberName ?? "-",
          ),
          componentLabel: isAdminFee
            ? "Biaya Admin (Pendapatan)"
            : "Pokok Angsuran (Piutang)",
          isAdminFee,
          paymentMethod: "KAS / BANK",
          amount: Number(c.amount || 0),
          recordedBy: c.recordedBy || "Bendahara",
          notes: c.description || "Pembayaran pinjaman",
        });
      });

    return Array.from(map.values()).sort((a, b) =>
      b.paymentDate.localeCompare(a.paymentDate),
    );
  }, [apiPayments, pinjamanList, cashTransaksi]);

  // Buka modal detail pembayaran jika openDetailId diberikan lewat route
  useEffect(() => {
    if (openDetailId && paymentRows.length > 0) {
      const found = paymentRows.find((r) =>
        matchesPublicId(openDetailId, r.id, r.receiptNumber),
      );
      if (found) {
        setMainTab("PAYMENTS");
        setSelectedPayment(found);
      }
    }
  }, [openDetailId, paymentRows]);

  const openPayModal = (row: NormalizedInstallmentRow) => {
    setPayTarget(row);
    setPayAmount(row.remainingBill || row.totalBill);
    setPayDate(new Date().toISOString().slice(0, 10));
    setPayMethod("tunai");
    setPayNotes(`Pembayaran angsuran bulan ke-${row.monthNumber} (${row.loanNumber})`);
  };

  const handleConfirmPay = async () => {
    if (!payTarget) return;
    if (!payAmount || payAmount <= 0) {
      notify("Nominal pembayaran harus lebih dari Rp 0.", "error");
      return;
    }

    try {
      await withActionLoading(
        async () => {
          await dispatch(
            payPinjamanInstallment({
              loanId: payTarget.loanId,
              installmentId: payTarget.installmentId,
              amount: payAmount,
              date: payDate,
              method: payMethod,
            }),
          ).unwrap();

          await handleRefresh();
          void dispatch(fetchKeuanganOverview());
          setPayTarget(null);
          return true;
        },
        {
          title: "Mencatat Pembayaran Angsuran",
          description: "Mengurangi sisa tagihan piutang dan membukukan kas masuk...",
          icon: "cash",
          successMessage: `Pembayaran angsuran ${payTarget.loanNumber} berhasil dicatat.`,
        },
      );
      notify(`Pembayaran angsuran ${payTarget.loanNumber} (${payTarget.memberName}) berhasil dibukukan.`);
    } catch (err: any) {
      notify(typeof err === "string" ? err : err?.message || "Gagal mencatat pembayaran angsuran.", "error");
    }
  };

  // Statistik KPI Terpadu
  const activeLoansCount = (Array.isArray(pinjamanList) ? pinjamanList : []).filter((l: any) =>
    ["aktif", "active", "extended", "macet"].includes(String(l.status || "").toLowerCase()),
  ).length;

  const totalRemainingPiutang = (Array.isArray(pinjamanList) ? pinjamanList : [])
    .filter((l: any) =>
      ["aktif", "active", "extended", "macet"].includes(String(l.status || "").toLowerCase()),
    )
    .reduce((sum, l: any) => sum + Number(l.sisa_pinjaman ?? l.remainingBalance ?? 0), 0);

  const overdueInstallmentsCount = installmentRows.filter(
    (r) => r.status !== "PAID" && r.dueDate && r.dueDate < today,
  ).length;

  const totalPaymentsReceived = paymentRows.reduce((sum, r) => sum + r.amount, 0);

  // Filter untuk BaseTable Tab 1 (Jadwal Angsuran)
  const installmentFilters: BaseTableFilter[] = [
    {
      value: "NEXT",
      label: "Tagihan Berikutnya",
      count: installmentRows.filter((r) => r.isNextPayable).length,
    },
    {
      value: "DUE",
      label: "Jatuh Tempo",
      count: installmentRows.filter((r) => r.status === "DUE").length,
    },
    {
      value: "UNPAID",
      label: "Semua Belum Lunas",
      count: installmentRows.filter((r) => r.status !== "PAID").length,
    },
    {
      value: "PAID",
      label: "Sudah Lunas",
      count: installmentRows.filter((r) => r.status === "PAID").length,
    },
    {
      value: "ALL",
      label: "Seluruh Jadwal",
      count: installmentRows.length,
      all: true,
    },
  ];

  const columnsInstallments: BaseTableColumn<NormalizedInstallmentRow>[] = [
    {
      key: "loan",
      header: "No. Pinjaman & Anggota",
      render: (r) => (
        <div>
          <span className="font-mono font-bold text-xs text-[#09A46E] block">
            {r.loanNumber}
          </span>
          <span className="font-semibold text-[#17211C] text-xs">
            {r.memberName}
          </span>
          {r.memberNumber && (
            <span className="text-[10px] text-[#7A857F] block">
              No. {r.memberNumber}
            </span>
          )}
        </div>
      ),
    },
    {
      key: "month",
      header: "Angsuran Ke",
      render: (r) => (
        <div>
          <span className="font-semibold text-[#17211C] text-xs">
            Bulan ke-{r.monthNumber}
          </span>
          <span className="text-[11px] text-[#7A857F] block">
            Periode {r.periodNumber}
          </span>
        </div>
      ),
    },
    {
      key: "dueDate",
      header: "Jatuh Tempo",
      render: (r) => (
        <span
          className={`text-xs whitespace-nowrap ${
            r.dueDate && r.dueDate < today && r.status !== "PAID"
              ? "text-rose-700 font-bold"
              : "text-[#526158]"
          }`}
        >
          {fmtDate(r.dueDate)}
        </span>
      ),
    },
    {
      key: "totalBill",
      header: "Tagihan Pokok",
      align: "right",
      render: (r) => (
        <span className="tabular-nums font-semibold text-xs text-[#17211C]">
          {rp(r.totalBill)}
        </span>
      ),
    },
    {
      key: "remainingBill",
      header: "Sisa Tagihan",
      align: "right",
      render: (r) => (
        <span
          className={`tabular-nums font-bold text-xs ${
            r.remainingBill > 0 ? "text-amber-800" : "text-emerald-700"
          }`}
        >
          {rp(r.remainingBill)}
        </span>
      ),
    },
    {
      key: "status",
      header: "Status",
      render: (r) => {
        if (r.status === "PAID") {
          return (
            <Badge variant="success" size="sm">
              Lunas
            </Badge>
          );
        }
        if (r.status === "DUE") {
          return (
            <Badge variant="warning" size="sm">
              Jatuh Tempo
            </Badge>
          );
        }
        return (
          <Badge variant="neutral" size="sm">
            Terjadwal
          </Badge>
        );
      },
    },
    {
      key: "actions",
      header: "Aksi",
      align: "right",
      render: (r) => (
        <div
          className="flex items-center justify-end gap-2"
          onClick={(e) => e.stopPropagation()}
        >
          {canRecordPayment && r.status !== "PAID" ? (
            <Button
              size="sm"
              variant={r.isNextPayable ? "primary" : "outline"}
              onClick={() => openPayModal(r)}
              className="text-xs"
            >
              Catat Bayar
            </Button>
          ) : r.status === "PAID" ? (
            <span className="inline-flex items-center gap-1 text-xs font-semibold text-emerald-700">
              <CheckCircle2 size={14} />
              Terselesaikan
            </span>
          ) : (
            <span className="text-xs text-[#7A857F]">-</span>
          )}
        </div>
      ),
    },
  ];

  const columnsPayments: BaseTableColumn<NormalizedPaymentRow>[] = [
    {
      key: "receipt",
      header: "No. Kwitansi / Referensi",
      render: (c) => (
        <span className="font-mono font-bold text-xs text-[#09A46E]">
          {c.receiptNumber}
        </span>
      ),
    },
    {
      key: "date",
      header: "Tanggal Bayar",
      render: (c) => (
        <span className="text-xs text-[#526158] whitespace-nowrap">
          {fmtDate(c.paymentDate)}
        </span>
      ),
    },
    {
      key: "loan",
      header: "Pinjaman & Peminjam",
      render: (c) => (
        <div>
          <div className="font-semibold text-[#17211C] text-xs">
            {c.memberName}
          </div>
          <div className="font-mono text-[11px] text-[#7A857F]">
            {c.loanNumber}
          </div>
        </div>
      ),
    },
    {
      key: "component",
      header: "Komponen",
      render: (c) => (
        <Badge variant={c.isAdminFee ? "success" : "info"} size="sm">
          {c.componentLabel}
        </Badge>
      ),
    },
    {
      key: "method",
      header: "Metode",
      render: (c) => (
        <span className="text-xs font-medium text-[#526158]">
          {c.paymentMethod}
        </span>
      ),
    },
    {
      key: "amount",
      header: "Nominal Diterima",
      align: "right",
      render: (c) => (
        <span className="tabular-nums font-bold text-emerald-700 text-xs">
          +{rp(c.amount)}
        </span>
      ),
    },
    {
      key: "action",
      header: "Rincian",
      align: "right",
      render: (c) => (
        <button
          type="button"
          onClick={(e) => {
            e.stopPropagation();
            setSelectedPayment(c);
          }}
          className="text-xs font-semibold text-[#09A46E] hover:underline cursor-pointer"
        >
          Kwitansi ↗
        </button>
      ),
    },
  ];

  const closeDetailModal = () => {
    setSelectedPayment(null);
    if (returnTo) {
      navigate(returnTo, { replace: true });
    }
  };

  return (
    <div className="space-y-6">
      <PageHeader
        title="Angsuran & Pembayaran Pinjaman"
        description="Pemantauan jadwal tagihan angsuran berjalan, pencatatan pelunasan cicilan pokok, dan riwayat kwitansi pembayaran pinjaman."
      />

      {notice}

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Pinjaman Berjalan"
          value={activeLoansCount}
          subValue="Pinjaman berstatus aktif"
        />
        <StatCard
          label="Sisa Pokok Piutang"
          value={rp(totalRemainingPiutang)}
          variant="highlight"
        />
        <StatCard
          label="Total Pembayaran Diterima"
          value={rp(totalPaymentsReceived)}
          subValue={`${paymentRows.length} transaksi tercatat`}
        />
        <StatCard
          label="Lewat Jatuh Tempo"
          value={overdueInstallmentsCount}
          subValue="Tanpa denda sesuai kebijakan"
        />
      </div>

      {/* Tab Switcher Utama: Jadwal Angsuran vs Riwayat Pembayaran */}
      <div className="flex border-b border-[#DCE3DE] gap-4 text-sm font-semibold">
        <button
          type="button"
          onClick={() => setMainTab("INSTALLMENTS")}
          className={`pb-3 px-1 border-b-2 cursor-pointer transition-all flex items-center gap-2 ${
            mainTab === "INSTALLMENTS"
              ? "border-[#075D20] text-[#075D20]"
              : "border-transparent text-[#7A857F] hover:text-[#17211C]"
          }`}
        >
          <CalendarCheck size={17} />
          <span>Jadwal & Tagihan Angsuran</span>
          <span className="text-xs py-0.5 px-2 rounded-full bg-stone-100 text-[#526158]">
            {installmentRows.filter((r) => r.status !== "PAID").length} Aktif
          </span>
        </button>

        <button
          type="button"
          onClick={() => setMainTab("PAYMENTS")}
          className={`pb-3 px-1 border-b-2 cursor-pointer transition-all flex items-center gap-2 ${
            mainTab === "PAYMENTS"
              ? "border-[#075D20] text-[#075D20]"
              : "border-transparent text-[#7A857F] hover:text-[#17211C]"
          }`}
        >
          <Receipt size={17} />
          <span>Riwayat Pembayaran & Kwitansi</span>
          <span className="text-xs py-0.5 px-2 rounded-full bg-stone-100 text-[#526158]">
            {paymentRows.length}
          </span>
        </button>
      </div>

      {mainTab === "INSTALLMENTS" ? (
        <BaseTable<NormalizedInstallmentRow>
          title="Jadwal Tagihan Angsuran Pinjaman"
          description="Pilih 'Catat Bayar' pada angsuran anggota untuk membukukan pembayaran cicilan ke kas koperasi."
          data={installmentRows}
          columns={columnsInstallments}
          rowKey={(r) => r.id}
          searchableText={(r) =>
            `${r.loanNumber} ${r.memberName} ${r.memberNumber} ${r.dueDate}`
          }
          searchPlaceholder="Cari no. pinjaman, nama anggota..."
          filters={installmentFilters}
          getFilterValue={(r) => {
            if (r.isNextPayable) return "NEXT";
            if (r.status === "DUE") return "DUE";
            if (r.status === "PAID") return "PAID";
            return "UNPAID";
          }}
          defaultFilterValue="UNPAID"
          onRefresh={handleRefresh}
          loading={pinjamanLoading}
          emptyTitle="Tidak Ada Tagihan Angsuran"
          emptyDescription="Belum ada jadwal angsuran pinjaman aktif yang sesuai dengan filter ini."
          onRowClick={(r) => {
            if (r.loanId) {
              navigate(
                ROUTES.admin.pinjaman.detail.replace(
                  ":id",
                  toPublicId(r.loanId, r.loanNumber),
                ),
              );
            }
          }}
        />
      ) : (
        <BaseTable<NormalizedPaymentRow>
          title="Buku Riwayat Pembayaran & Kwitansi Pinjaman"
          description="Seluruh catatan pelunasan pokok pinjaman dan biaya administrasi periode yang telah masuk ke kas."
          data={paymentRows}
          columns={columnsPayments}
          rowKey={(r) => r.id}
          searchableText={(r) =>
            `${r.receiptNumber} ${r.loanNumber} ${r.memberName} ${r.notes} ${r.paymentMethod}`
          }
          searchPlaceholder="Cari no. kwitansi, no. pinjaman, nama peminjam..."
          onRefresh={handleRefresh}
          loading={loadingPayments || pinjamanLoading}
          emptyTitle="Belum Ada Riwayat Pembayaran"
          emptyDescription="Catatan pembayaran angsuran pinjaman akan muncul di sini setelah dibukukan."
          onRowClick={(r) => setSelectedPayment(r)}
        />
      )}

      {/* Modal Catat Pembayaran Angsuran */}
      <Modal
        isOpen={!!payTarget}
        onClose={() => setPayTarget(null)}
        title="Catat Pembayaran Angsuran Pinjaman"
        subtitle={
          payTarget
            ? `${payTarget.loanNumber} • ${payTarget.memberName} (Bulan ke-${payTarget.monthNumber})`
            : undefined
        }
        maxWidth="md"
      >
        {payTarget && (
          <div className="space-y-4 text-xs">
            <div className="p-3.5 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-1.5">
              <div className="flex justify-between">
                <span className="text-[#526158]">Peminjam:</span>
                <strong className="text-[#17211C]">{payTarget.memberName}</strong>
              </div>
              <div className="flex justify-between">
                <span className="text-[#526158]">No. Pinjaman:</span>
                <span className="font-mono font-bold text-[#09A46E]">
                  {payTarget.loanNumber}
                </span>
              </div>
              <div className="flex justify-between">
                <span className="text-[#526158]">Angsuran / Jatuh Tempo:</span>
                <span className="font-semibold text-[#17211C]">
                  Bulan ke-{payTarget.monthNumber} ({fmtDate(payTarget.dueDate)})
                </span>
              </div>
              <div className="flex justify-between pt-1.5 border-t border-[#DCE3DE]">
                <span className="text-[#526158] font-semibold">Sisa Tagihan Bulan Ini:</span>
                <span className="font-mono font-bold text-emerald-700 text-sm">
                  {rp(payTarget.remainingBill)}
                </span>
              </div>
            </div>

            <Field label="Nominal Pembayaran (Rupiah) *">
              <MoneyInput value={payAmount} onChange={setPayAmount} />
            </Field>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <Field label="Tanggal Pembayaran *">
                <TextInput
                  type="date"
                  value={payDate}
                  onChange={(e) => setPayDate(e.target.value)}
                />
              </Field>

              <Field label="Metode Pembayaran *">
                <SelectInput
                  value={payMethod}
                  onChange={(e) => setPayMethod(e.target.value)}
                >
                  <option value="tunai">Kas Tunai</option>
                  <option value="transfer">Transfer Bank</option>
                  <option value="qris">QRIS Koperasi</option>
                </SelectInput>
              </Field>
            </div>

            <Field label="Catatan Kwitansi">
              <TextInput
                value={payNotes}
                onChange={(e) => setPayNotes(e.target.value)}
                placeholder="Catatan pembayaran angsuran..."
              />
            </Field>

            <div className="flex justify-end gap-2 pt-3 border-t border-[#DCE3DE]">
              <Button
                type="button"
                variant="outline"
                size="sm"
                onClick={() => setPayTarget(null)}
              >
                Batal
              </Button>
              <Button
                type="button"
                variant="primary"
                size="sm"
                onClick={() => void handleConfirmPay()}
              >
                Simpan & Bukukan Pembayaran
              </Button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal Detail Kwitansi Pembayaran */}
      <Modal
        isOpen={!!selectedPayment}
        onClose={closeDetailModal}
        title={selectedPayment?.receiptNumber ?? "Rincian Kwitansi Pembayaran"}
        subtitle={selectedPayment ? fmtDate(selectedPayment.paymentDate) : undefined}
        maxWidth="sm"
      >
        {selectedPayment && (
          <div className="space-y-3 text-xs">
            <div className="space-y-2">
              {[
                ["No. Kwitansi", selectedPayment.receiptNumber],
                ["No. Pinjaman", selectedPayment.loanNumber],
                ["Nama Peminjam", selectedPayment.memberName],
                ["Komponen", selectedPayment.componentLabel],
                ["Metode Pembayaran", selectedPayment.paymentMethod],
                ["Nominal Dibayar", rp(selectedPayment.amount)],
                ["Dicatat Oleh", selectedPayment.recordedBy],
              ].map(([k, v]) => (
                <div
                  key={k}
                  className="flex justify-between border-b border-[#F0F3EF] py-1.5"
                >
                  <span className="text-[#7A857F]">{k}</span>
                  <span className="font-semibold text-[#17211C]">{v}</span>
                </div>
              ))}
            </div>

            <p className="p-2.5 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] text-[#526158]">
              {selectedPayment.notes}
            </p>

            {selectedPayment.loanId && (
              <div className="flex justify-between items-center pt-2">
                <button
                  type="button"
                  className="text-[#09A46E] font-semibold hover:underline cursor-pointer"
                  onClick={() =>
                    navigate(
                      ROUTES.admin.pinjaman.detail.replace(
                        ":id",
                        toPublicId(selectedPayment.loanId, selectedPayment.loanNumber),
                      ),
                    )
                  }
                >
                  Buka detail pinjaman →
                </button>
                <Button variant="secondary" size="sm" onClick={closeDetailModal}>
                  Tutup
                </Button>
              </div>
            )}
          </div>
        )}
      </Modal>
    </div>
  );
}
