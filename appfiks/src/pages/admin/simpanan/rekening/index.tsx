import { useState, useEffect, useMemo } from "react";
import { useNavigate } from "react-router-dom";
import { Plus, RefreshCw, Search, BookOpen, Users, Edit3, Trash2, ExternalLink } from "lucide-react";
import { ROUTES } from "@/config/routes";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import {
  fetchSimpanan,
  fetchSimpananAccounts,
  fetchJenisSimpanan,
  createSimpananAccount,
  updateSimpananAccount,
  deleteSimpananAccount,
} from "@/store/slices/simpananSlice";
import { fetchAnggota } from "@/store/slices/anggotaSlice";
import { StatCard } from "@/components/ui/StatCard";
import { Badge } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";
import { Modal } from "@/components/ui/Modal";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable, { type Column } from "@/components/common/DataTable";
import { Field, SelectInput, MoneyInput } from "@/components/common/Field";
import { fmtDate, rp } from "@/utils/format";
import { toPublicId } from "@/utils/identifier";
import type { Anggota, SimpananAccount } from "@/types";

export default function AdminSimpananRekeningIndexPage() {
  const dispatch = useAppDispatch();
  const navigate = useNavigate();

  const anggotaList = useAppSelector((state) => state.anggota.allItems);
  const simpananList = useAppSelector((state) => state.simpanan.allItems);
  const accounts = useAppSelector((state) => state.simpanan.accounts);
  const jenisSimpananItems = useAppSelector((state) => state.simpanan.jenisSimpananItems);
  const loadingAccounts = useAppSelector((state) => state.simpanan.loadingAccounts);

  const [activeTab, setActiveTab] = useState<"rekening" | "rekap">("rekening");
  const [search, setSearch] = useState("");
  const [filterJenis, setFilterJenis] = useState("ALL");
  const [filterStatus, setFilterStatus] = useState("ALL");
  const [isRefreshing, setIsRefreshing] = useState(false);

  // Modal State Buka Rekening
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [createForm, setCreateForm] = useState({
    id_anggota: "",
    id_jenis_simpanan: "",
    target_simpanan: 0,
    status: "aktif",
  });
  const [createError, setCreateError] = useState("");
  const [isSubmittingCreate, setIsSubmittingCreate] = useState(false);

  // Modal State Edit Rekening
  const [isEditOpen, setIsEditOpen] = useState(false);
  const [editingAccount, setEditingAccount] = useState<SimpananAccount | null>(null);
  const [editForm, setEditForm] = useState({
    target_simpanan: 0,
    status: "aktif",
  });
  const [editError, setEditError] = useState("");
  const [isSubmittingEdit, setIsSubmittingEdit] = useState(false);

  // Modal State Delete / Tutup Rekening
  const [isDeleteOpen, setIsDeleteOpen] = useState(false);
  const [deletingAccount, setDeletingAccount] = useState<SimpananAccount | null>(null);
  const [isSubmittingDelete, setIsSubmittingDelete] = useState(false);

  // Load Data on Mount
  const loadAllData = async (force = false) => {
    setIsRefreshing(true);
    try {
      await Promise.all([
        dispatch(fetchSimpananAccounts({ all: true, force })).unwrap().catch(() => { }),
        dispatch(fetchSimpanan({ force })).unwrap().catch(() => { }),
        dispatch(fetchAnggota({ force })).unwrap().catch(() => { }),
        dispatch(fetchJenisSimpanan({ force })).unwrap().catch(() => { }),
      ]);
    } finally {
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    loadAllData(false);
  }, [dispatch]);

  // Anggota aktif filter (status aktif atau ACTIVE)
  const activeAnggota = useMemo(() => {
    return anggotaList.filter((m) => {
      const st = String(m.status || (m as any).status_keanggotaan || "").toLowerCase();
      return st === "aktif" || st === "active";
    });
  }, [anggotaList]);

  // Hitung summary rekapitulasi anggota dari transaksi yang berstatus sah ('diterima')
  const summaries = useMemo(() => {
    const map = new Map<string, { pokok: number; wajib: number; sukarela: number; total: number; lastDate?: string }>();
    simpananList.forEach((entry) => {
      const entryStatus = String(entry.status || "").toLowerCase();
      // Hanya transaksi yang sudah diverifikasi / diterima
      if (entryStatus !== "diterima" && entryStatus !== "terverifikasi") return;

      const memberKey = String(entry.memberId || (entry as any).id_anggota || "");
      if (!memberKey) return;

      const current = map.get(memberKey) ?? { pokok: 0, wajib: 0, sukarela: 0, total: 0 };
      const amount = Number(entry.amount || (entry as any).nominal || 0);
      const isSetor = (entry as any).jenis_transaksi !== "tarik";
      const signedAmount = isSetor ? amount : -amount;

      const typeStr = String(entry.type || (entry as any).jenis_simpanan || "").toUpperCase();
      if (typeStr.includes("POKOK")) {
        current.pokok += signedAmount;
      } else if (typeStr.includes("WAJIB")) {
        current.wajib += signedAmount;
      } else {
        current.sukarela += signedAmount;
      }
      current.total += signedAmount;

      const tDate = entry.transactionDate || (entry as any).tanggal_pembayaran;
      if (tDate && (!current.lastDate || tDate > current.lastDate)) {
        current.lastDate = tDate;
      }

      map.set(memberKey, current);
    });
    return map;
  }, [simpananList]);

  const summaryOf = (anggotaId: string) =>
    summaries.get(String(anggotaId)) ?? { pokok: 0, wajib: 0, sukarela: 0, total: 0 };

  // Filtered Accounts untuk Tab 1
  const filteredAccounts = useMemo(() => {
    return accounts.filter((acc) => {
      // Search
      const noRek = String(acc.nomor_rekening_simpanan || "").toLowerCase();
      const nama = String(acc.anggota?.nama_lengkap || "").toLowerCase();
      const noAnggota = String(acc.anggota?.nomor_anggota || "").toLowerCase();
      const q = search.toLowerCase().trim();
      const matchSearch = !q || noRek.includes(q) || nama.includes(q) || noAnggota.includes(q);

      // Filter Jenis
      const kodeJenis = String(acc.jenis_simpanan?.kode || "").toUpperCase();
      const matchJenis = filterJenis === "ALL" || kodeJenis === filterJenis;

      // Filter Status
      const st = String(acc.status || "").toLowerCase();
      const matchStatus = filterStatus === "ALL" || st === filterStatus.toLowerCase();

      return matchSearch && matchJenis && matchStatus;
    });
  }, [accounts, search, filterJenis, filterStatus]);

  // Statistik Keseluruhan
  const totalRekening = accounts.length;
  const activeRekeningCount = accounts.filter(
    (a) => String(a.status || "").toLowerCase() === "aktif"
  ).length;
  const totalSimpananSah = accounts.reduce((sum, a) => sum + Number(a.saldo || 0), 0);
  const totalAnggotaPunyaRekening = new Set(accounts.map((a) => a.id_anggota)).size;

  // Handler Open Buka Rekening Modal
  const handleOpenCreateModal = () => {
    setCreateForm({
      id_anggota: activeAnggota[0]?.id ? String(activeAnggota[0].id) : "",
      id_jenis_simpanan: jenisSimpananItems[0]?.id_jenis_simpanan
        ? String(jenisSimpananItems[0].id_jenis_simpanan)
        : "",
      target_simpanan: 0,
      status: "aktif",
    });
    setCreateError("");
    setIsCreateOpen(true);
  };

  // Submit Buka Rekening
  const handleSubmitCreate = async () => {
    setCreateError("");
    if (!createForm.id_anggota) {
      setCreateError("Silakan pilih anggota.");
      return;
    }
    if (!createForm.id_jenis_simpanan) {
      setCreateError("Silakan pilih jenis simpanan.");
      return;
    }

    try {
      setIsSubmittingCreate(true);
      await dispatch(
        createSimpananAccount({
          id_anggota: Number(createForm.id_anggota),
          id_jenis_simpanan: Number(createForm.id_jenis_simpanan),
          target_simpanan: Number(createForm.target_simpanan) || null,
          status: createForm.status,
        })
      ).unwrap();

      setIsCreateOpen(false);
      // Reload untuk memastikan data lengkap dengan relasi
      dispatch(fetchSimpananAccounts({ all: true, force: true }));
    } catch (err: any) {
      setCreateError(typeof err === "string" ? err : err?.message || "Gagal membuka rekening.");
    } finally {
      setIsSubmittingCreate(false);
    }
  };

  // Handler Open Edit Modal
  const handleOpenEditModal = (acc: SimpananAccount) => {
    setEditingAccount(acc);
    setEditForm({
      target_simpanan: Number(acc.target_simpanan || 0),
      status: String(acc.status || "aktif").toLowerCase(),
    });
    setEditError("");
    setIsEditOpen(true);
  };

  // Submit Edit Rekening
  const handleSubmitEdit = async () => {
    if (!editingAccount) return;
    setEditError("");
    const id = editingAccount.id_simpanan ?? editingAccount.id;
    if (!id) return;

    try {
      setIsSubmittingEdit(true);
      await dispatch(
        updateSimpananAccount({
          id,
          data: {
            target_simpanan: Number(editForm.target_simpanan) || null,
            status: editForm.status,
          },
        })
      ).unwrap();

      setIsEditOpen(false);
      dispatch(fetchSimpananAccounts({ all: true, force: true }));
    } catch (err: any) {
      setEditError(typeof err === "string" ? err : err?.message || "Gagal memperbarui rekening.");
    } finally {
      setIsSubmittingEdit(false);
    }
  };

  // Handler Open Delete Modal
  const handleOpenDeleteModal = (acc: SimpananAccount) => {
    setDeletingAccount(acc);
    setIsDeleteOpen(true);
  };

  // Submit Delete / Tutup Rekening
  const handleSubmitDelete = async () => {
    if (!deletingAccount) return;
    const id = deletingAccount.id_simpanan ?? deletingAccount.id;
    if (!id) return;

    try {
      setIsSubmittingDelete(true);
      await dispatch(deleteSimpananAccount(id)).unwrap();
      setIsDeleteOpen(false);
      dispatch(fetchSimpananAccounts({ all: true, force: true }));
    } catch (err: any) {
      alert(typeof err === "string" ? err : err?.message || "Gagal menutup rekening.");
    } finally {
      setIsSubmittingDelete(false);
    }
  };

  // Kolom Tabel Rekening Simpanan (Tab 1)
  const columnsRekening: Column<SimpananAccount>[] = [
    {
      key: "no_rek",
      header: "No. Rekening",
      render: (acc) => (
        <span className="font-mono font-bold text-[#09A46E]">
          {acc.nomor_rekening_simpanan || `#${acc.id_simpanan ?? acc.id}`}
        </span>
      ),
    },
    {
      key: "anggota",
      header: "Anggota",
      render: (acc) => (
        <div>
          <div className="font-semibold text-[#17211C]">
            {acc.anggota?.nama_lengkap || `Anggota #${acc.id_anggota}`}
          </div>
          <div className="text-xs text-[#526158]">
            {acc.anggota?.nomor_anggota ? `No. ${acc.anggota.nomor_anggota}` : "Calon / Anggota"}
          </div>
        </div>
      ),
    },
    {
      key: "jenis",
      header: "Jenis Simpanan",
      render: (acc) => {
        const kode = String(acc.jenis_simpanan?.kode || "").toUpperCase();
        const nama = acc.jenis_simpanan?.nama || kode || "Simpanan";
        let variant: "info" | "neutral" | "warning" = "info";
        if (kode === "WAJIB") variant = "neutral";
        if (kode === "SUKARELA") variant = "warning";
        return (
          <Badge variant={variant} size="sm">
            {nama}
          </Badge>
        );
      },
    },
    {
      key: "saldo",
      header: "Saldo Terverifikasi",
      align: "right",
      render: (acc) => (
        <span className="tabular-nums font-bold text-emerald-700">
          {rp(Number(acc.saldo || 0))}
        </span>
      ),
    },
    {
      key: "target",
      header: "Target Simpanan",
      align: "right",
      render: (acc) => (
        <span className="tabular-nums text-xs text-[#526158]">
          {acc.target_simpanan ? rp(Number(acc.target_simpanan)) : "-"}
        </span>
      ),
    },
    {
      key: "tgl",
      header: "Tgl Buka",
      render: (acc) => (
        <span className="text-xs text-[#526158]">
          {acc.tanggal_dibuka ? fmtDate(acc.tanggal_dibuka) : "-"}
        </span>
      ),
    },
    {
      key: "status",
      header: "Status",
      render: (acc) => {
        const st = String(acc.status || "").toLowerCase();
        let variant: "success" | "danger" | "warning" = "success";
        let label = "Aktif";
        if (st === "ditutup" || st === "closed") {
          variant = "danger";
          label = "Ditutup";
        } else if (st === "dibekukan") {
          variant = "warning";
          label = "Dibekukan";
        }
        return (
          <Badge variant={variant} size="sm">
            {label}
          </Badge>
        );
      },
    },
    {
      key: "actions",
      header: "Aksi",
      align: "right",
      render: (acc) => {
        const memberId = acc.id_anggota ?? (acc.anggota as any)?.id_anggota;
        return (
          <div className="flex items-center justify-end gap-1" onClick={(e) => e.stopPropagation()}>
            <button
              type="button"
              onClick={() => {
                const rawTargetId = memberId ?? acc.id_simpanan ?? acc.id;
                const targetCode =
                  (acc.anggota as any)?.nomor_anggota ||
                  acc.nomor_rekening_simpanan ||
                  "rek";
                const slug = toPublicId(rawTargetId, targetCode);
                navigate(ROUTES.admin.simpanan.rekening.detail.replace(":id", slug));
              }}
              title="Lihat Mutasi & Detail"
              className="p-1.5 text-xs text-[#09A46E] hover:bg-[#EAF5EF] rounded-lg transition"
            >
              <ExternalLink className="w-4 h-4" />
            </button>
            <button
              type="button"
              onClick={() => handleOpenEditModal(acc)}
              title="Edit Target / Status"
              className="p-1.5 text-xs text-amber-600 hover:bg-amber-50 rounded-lg transition"
            >
              <Edit3 className="w-4 h-4" />
            </button>
            <button
              type="button"
              onClick={() => handleOpenDeleteModal(acc)}
              title="Tutup / Hapus Rekening"
              className="p-1.5 text-xs text-rose-600 hover:bg-rose-50 rounded-lg transition"
            >
              <Trash2 className="w-4 h-4" />
            </button>
          </div>
        );
      },
    },
  ];

  // Kolom Tabel Rekapitulasi per Anggota (Tab 2)
  const columnsRekap: Column<Anggota>[] = [
    {
      key: "n",
      header: "No. Anggota",
      render: (m) => (
        <span className="font-mono font-semibold text-[#09A46E]">
          {m.memberNumber || (m as any).nomor_anggota || "-"}
        </span>
      ),
    },
    {
      key: "m",
      header: "Anggota",
      render: (m) => (
        <div>
          <span className="font-semibold text-[#17211C]">
            {m.fullName || (m as any).nama_lengkap || "-"}
          </span>
          <div className="text-xs text-[#526158]">
            {m.email || (m as any).nomor_telepon || ""}
          </div>
        </div>
      ),
    },
    {
      key: "p",
      header: "Simpanan Pokok",
      align: "right",
      render: (m) => rp(summaryOf(String(m.id ?? (m as any).id_anggota)).pokok),
    },
    {
      key: "w",
      header: "Simpanan Wajib",
      align: "right",
      render: (m) => rp(summaryOf(String(m.id ?? (m as any).id_anggota)).wajib),
    },
    {
      key: "s",
      header: "Simpanan Sukarela",
      align: "right",
      render: (m) => rp(summaryOf(String(m.id ?? (m as any).id_anggota)).sukarela),
    },
    {
      key: "t",
      header: "Total Simpanan Sah",
      align: "right",
      render: (m) => (
        <span className="tabular-nums font-bold text-emerald-700">
          {rp(summaryOf(String(m.id ?? (m as any).id_anggota)).total)}
        </span>
      ),
    },
    {
      key: "l",
      header: "Setoran Terakhir",
      render: (m) => {
        const lastDate = summaryOf(String(m.id ?? (m as any).id_anggota)).lastDate;
        return lastDate ? fmtDate(lastDate) : "-";
      },
    },
  ];

  return (
    <div className="space-y-6">
      <PageHeader
        title="Rekening Simpanan Koperasi"
        description="Manajemen buku rekening simpanan anggota, pemantauan saldo sah, pembukaan rekening baru, dan mutasi transaksi."
        actions={
          <div className="flex items-center gap-2">
            <Button
              variant="outline"
              size="sm"
              onClick={() => loadAllData(true)}
              disabled={isRefreshing}
            >
              <RefreshCw className={`w-4 h-4 mr-1.5 ${isRefreshing ? "animate-spin" : ""}`} />
              Segarkan
            </Button>
            <Button
              variant="primary"
              size="sm"
              onClick={handleOpenCreateModal}
            >
              <Plus className="w-4 h-4 mr-1.5" />
              Buka Rekening Baru
            </Button>
          </div>
        }
      />

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Total Rekening"
          value={totalRekening}
          subValue={`${activeRekeningCount} aktif`}
        />
        <StatCard
          label="Total Simpanan Sah"
          value={rp(totalSimpananSah)}
          variant="highlight"
        />
        <StatCard
          label="Anggota Berrekening"
          value={totalAnggotaPunyaRekening}
          subValue={`dari ${activeAnggota.length} anggota aktif`}
        />
        <StatCard
          label="Rata-rata / Anggota"
          value={rp(totalAnggotaPunyaRekening ? totalSimpananSah / totalAnggotaPunyaRekening : 0)}
        />
      </div>

      {/* Tab Switcher & Filters */}
      <Card>
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-4 pb-4 border-b border-[#EAF0EC]">
          {/* Tabs */}
          <div className="flex items-center gap-2 bg-[#F0F4F1] p-1 rounded-xl">
            <button
              type="button"
              onClick={() => setActiveTab("rekening")}
              className={`flex items-center gap-2 px-3.5 py-1.5 text-xs font-semibold rounded-lg transition ${activeTab === "rekening"
                ? "bg-white text-[#09A46E] shadow-sm"
                : "text-[#526158] hover:text-[#17211C]"
                }`}
            >
              <BookOpen className="w-4 h-4" />
              Buku Rekening Simpanan ({accounts.length})
            </button>
            <button
              type="button"
              onClick={() => setActiveTab("rekap")}
              className={`flex items-center gap-2 px-3.5 py-1.5 text-xs font-semibold rounded-lg transition ${activeTab === "rekap"
                ? "bg-white text-[#09A46E] shadow-sm"
                : "text-[#526158] hover:text-[#17211C]"
                }`}
            >
              <Users className="w-4 h-4" />
              Rekapitulasi Anggota ({activeAnggota.length})
            </button>
          </div>

          {/* Search & Filter Controls */}
          {activeTab === "rekening" ? (
            <div className="flex flex-wrap items-center gap-2">
              <div className="relative">
                <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-[#8A9E92]" />
                <input
                  type="text"
                  placeholder="Cari no rek / nama..."
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  className="pl-9 pr-3 py-1.5 text-xs rounded-xl border border-[#DCE3DE] bg-[#F8FAF7] focus:outline-none focus:border-[#09A46E] w-48"
                />
              </div>

              <select
                value={filterJenis}
                onChange={(e) => setFilterJenis(e.target.value)}
                className="px-2.5 py-1.5 text-xs rounded-xl border border-[#DCE3DE] bg-[#F8FAF7] focus:outline-none focus:border-[#09A46E]"
              >
                <option value="ALL">Semua Jenis</option>
                {jenisSimpananItems.map((j) => (
                  <option key={j.id_jenis_simpanan} value={j.kode.toUpperCase()}>
                    {j.nama}
                  </option>
                ))}
              </select>

              <select
                value={filterStatus}
                onChange={(e) => setFilterStatus(e.target.value)}
                className="px-2.5 py-1.5 text-xs rounded-xl border border-[#DCE3DE] bg-[#F8FAF7] focus:outline-none focus:border-[#09A46E]"
              >
                <option value="ALL">Semua Status</option>
                <option value="aktif">Aktif</option>
                <option value="dibekukan">Dibekukan</option>
                <option value="ditutup">Ditutup</option>
              </select>
            </div>
          ) : (
            <div className="text-xs text-[#526158]">
              Menampilkan rekapitulasi simpanan sah seluruh anggota aktif.
            </div>
          )}
        </div>

        {/* Table Content */}
        <div className="pt-4">
          {activeTab === "rekening" ? (
            <DataTable
              rows={filteredAccounts}
              columns={columnsRekening}
              rowKey={(acc) => String(acc.id_simpanan ?? acc.id ?? acc.nomor_rekening_simpanan)}
              emptyTitle="Tidak Ada Rekening Simpanan"
              emptyDescription={
                loadingAccounts
                  ? "Sedang memuat buku rekening..."
                  : "Belum ada rekening simpanan yang sesuai dengan filter."
              }
              onRowClick={(acc) => {
                const rawTargetId = acc.id_anggota ?? acc.id_simpanan ?? acc.id;
                const targetCode =
                  (acc.anggota as any)?.nomor_anggota ||
                  acc.nomor_rekening_simpanan ||
                  "rek";
                const slug = toPublicId(rawTargetId, targetCode);
                navigate(ROUTES.admin.simpanan.rekening.detail.replace(":id", slug));
              }}
            />
          ) : (
            <DataTable
              rows={activeAnggota}
              columns={columnsRekap}
              rowKey={(m) => String(m.id ?? (m as any).id_anggota)}
              searchText={(m) =>
                `${m.memberNumber || (m as any).nomor_anggota || ""} ${m.fullName || (m as any).nama_lengkap || ""
                }`
              }
              onRowClick={(m) => {
                const rawId = m.id ?? (m as any).id_anggota;
                const code = m.memberNumber || (m as any).nomor_anggota || "ang";
                const slug = toPublicId(rawId, code);
                navigate(ROUTES.admin.simpanan.rekening.detail.replace(":id", slug));
              }}
              emptyTitle="Tidak Ada Anggota Aktif"
            />
          )}
        </div>
      </Card>

      {/* MODAL: Buka Rekening Baru */}
      <Modal
        isOpen={isCreateOpen}
        onClose={() => setIsCreateOpen(false)}
        title="Buka Rekening Simpanan Baru"
        maxWidth="md"
      >
        <div className="space-y-4 text-xs">
          {createError && (
            <div className="p-3 bg-rose-50 text-rose-700 rounded-xl border border-rose-200">
              {createError}
            </div>
          )}

          <Field label="Pilih Anggota *">
            <SelectInput
              value={createForm.id_anggota}
              onChange={(e) =>
                setCreateForm((prev) => ({ ...prev, id_anggota: e.target.value }))
              }
            >
              <option value="">-- Pilih Anggota --</option>
              {activeAnggota.map((m) => (
                <option key={String(m.id ?? (m as any).id_anggota)} value={String(m.id ?? (m as any).id_anggota)}>
                  {m.fullName || (m as any).nama_lengkap} ({m.memberNumber || (m as any).nomor_anggota || "Calon"})
                </option>
              ))}
            </SelectInput>
          </Field>

          <Field label="Jenis Simpanan *">
            <SelectInput
              value={createForm.id_jenis_simpanan}
              onChange={(e) =>
                setCreateForm((prev) => ({ ...prev, id_jenis_simpanan: e.target.value }))
              }
            >
              <option value="">-- Pilih Jenis Simpanan --</option>
              {jenisSimpananItems.map((j) => (
                <option key={j.id_jenis_simpanan} value={String(j.id_jenis_simpanan)}>
                  {j.nama} ({j.kode}) {j.nominal_standar ? `- Standar ${rp(Number(j.nominal_standar))}` : ""}
                </option>
              ))}
            </SelectInput>
          </Field>

          <Field label="Target Simpanan (Opsional)" hint="Kosongkan atau isi 0 jika tidak ada target tertentu">
            <MoneyInput
              value={createForm.target_simpanan}
              onChange={(val) => setCreateForm((prev) => ({ ...prev, target_simpanan: val }))}
              placeholder="0"
            />
          </Field>

          <Field label="Status Rekening">
            <SelectInput
              value={createForm.status}
              onChange={(e) =>
                setCreateForm((prev) => ({ ...prev, status: e.target.value }))
              }
            >
              <option value="aktif">Aktif</option>
              <option value="dibekukan">Dibekukan</option>
            </SelectInput>
          </Field>

          <div className="flex justify-end gap-2 pt-4 border-t border-[#EAF0EC]">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setIsCreateOpen(false)}
              disabled={isSubmittingCreate}
            >
              Batal
            </Button>
            <Button
              type="button"
              variant="primary"
              size="sm"
              onClick={handleSubmitCreate}
              disabled={isSubmittingCreate}
            >
              {isSubmittingCreate ? "Membuka..." : "Buka Rekening"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* MODAL: Edit Rekening */}
      <Modal
        isOpen={isEditOpen}
        onClose={() => setIsEditOpen(false)}
        title="Ubah Rekening Simpanan"
        maxWidth="md"
      >
        <div className="space-y-4 text-xs">
          {editError && (
            <div className="p-3 bg-rose-50 text-rose-700 rounded-xl border border-rose-200">
              {editError}
            </div>
          )}

          {editingAccount && (
            <div className="p-3 bg-[#F8FAF7] rounded-xl border border-[#DCE3DE] space-y-1">
              <div className="font-semibold text-[#17211C]">
                {editingAccount.anggota?.nama_lengkap}
              </div>
              <div className="text-[#526158]">
                Rekening: <span className="font-mono font-bold text-[#09A46E]">{editingAccount.nomor_rekening_simpanan}</span> ({editingAccount.jenis_simpanan?.nama})
              </div>
              <div className="text-emerald-700 font-bold">
                Saldo Sah Saat Ini: {rp(Number(editingAccount.saldo || 0))}
              </div>
            </div>
          )}

          <Field label="Target Simpanan (Rupiah)">
            <MoneyInput
              value={editForm.target_simpanan}
              onChange={(val) => setEditForm((prev) => ({ ...prev, target_simpanan: val }))}
              placeholder="0"
            />
          </Field>

          <Field label="Status Rekening">
            <SelectInput
              value={editForm.status}
              onChange={(e) =>
                setEditForm((prev) => ({ ...prev, status: e.target.value }))
              }
            >
              <option value="aktif">Aktif</option>
              <option value="dibekukan">Dibekukan</option>
              <option value="ditutup">Ditutup</option>
            </SelectInput>
          </Field>

          <div className="flex justify-end gap-2 pt-4 border-t border-[#EAF0EC]">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setIsEditOpen(false)}
              disabled={isSubmittingEdit}
            >
              Batal
            </Button>
            <Button
              type="button"
              variant="primary"
              size="sm"
              onClick={handleSubmitEdit}
              disabled={isSubmittingEdit}
            >
              {isSubmittingEdit ? "Menyimpan..." : "Simpan Perubahan"}
            </Button>
          </div>
        </div>
      </Modal>

      {/* MODAL: Konfirmasi Tutup / Hapus Rekening */}
      <Modal
        isOpen={isDeleteOpen}
        onClose={() => setIsDeleteOpen(false)}
        title="Konfirmasi Penutupan Rekening"
        maxWidth="sm"
      >
        <div className="space-y-4 text-xs">
          <p className="text-[#526158]">
            Apakah Anda yakin ingin menutup / menghapus rekening simpanan berikut?
          </p>

          {deletingAccount && (
            <div className="p-3 bg-amber-50 rounded-xl border border-amber-200 space-y-1">
              <div className="font-bold text-[#17211C]">
                {deletingAccount.nomor_rekening_simpanan}
              </div>
              <div className="text-[#526158]">
                Pemilik: {deletingAccount.anggota?.nama_lengkap}
              </div>
              <div className="text-amber-800 font-semibold">
                Saldo: {rp(Number(deletingAccount.saldo || 0))}
              </div>
            </div>
          )}

          <p className="text-[11px] text-[#8A9E92]">
            Catatan: Jika rekening sudah memiliki riwayat mutasi transaksi, sistem akan mengubah status menjadi <strong>Ditutup</strong> untuk menjaga integritas pembukuan akuntansi keuangan.
          </p>

          <div className="flex justify-end gap-2 pt-4 border-t border-[#EAF0EC]">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={() => setIsDeleteOpen(false)}
              disabled={isSubmittingDelete}
            >
              Batal
            </Button>
            <Button
              type="button"
              variant="danger"
              size="sm"
              onClick={handleSubmitDelete}
              disabled={isSubmittingDelete}
            >
              {isSubmittingDelete ? "Memproses..." : "Tutup / Hapus"}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
