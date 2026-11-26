import React, { useEffect, useMemo, useRef, useState } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import {
  ArrowDownLeft,
  ArrowRight,
  ArrowUpRight,
  BookOpen,
  Boxes,
  Briefcase,
  Building2,
  Coins,
  CornerDownLeft,
  FileSpreadsheet,
  Globe,
  LayoutGrid,
  Search,
  Settings,
  ShieldCheck,
  Sparkles,
  Users,
  Wallet,
  X,
} from "lucide-react";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { fetchAnggota } from "@/store/slices/anggotaSlice";
import { fetchKeuanganTransaksi } from "@/store/slices/keuanganSlice";
import { fetchManagedPengguna } from "@/store/slices/penggunaSlice";
import { fetchPinjaman } from "@/store/slices/pinjamanSlice";
import { fetchSimpanan } from "@/store/slices/simpananSlice";
import {
  ADMIN_MENU,
  SECTION_NAV,
  SYSTEM_NAV_ITEMS,
} from "@/config/navigation";
import { canAccess } from "@/config/access";
import { ROUTES } from "@/config/routes";

export interface GlobalSearchMenuItem {
  id: string;
  label: string;
  shortLabel: string;
  icon: React.ReactNode;
  path: string;
  badgeCount?: number;
}

interface GlobalSearchModalProps {
  isOpen: boolean;
  onClose: () => void;
  onOpenProfile?: () => void;
}

type ResultCategory = "modules" | "members" | "loans" | "savings" | "cash";
type FilterKey = "all" | ResultCategory;

interface ResultItem {
  key: string;
  category: ResultCategory;
  title: string;
  subtitle: React.ReactNode;
  icon: React.ReactNode;
  iconClass: string;
  trailing?: React.ReactNode;
  target: string;
}

const CATEGORY_META: Record<
  ResultCategory,
  { label: string; icon: React.ReactNode }
> = {
  modules: { label: "Modul Navigasi", icon: <LayoutGrid size={13} /> },
  members: { label: "Data Anggota", icon: <Users size={13} /> },
  loans: { label: "Pinjaman & Pembiayaan", icon: <Coins size={13} /> },
  savings: { label: "Simpanan Anggota", icon: <Wallet size={13} /> },
  cash: { label: "Buku Kas & Jurnal", icon: <BookOpen size={13} /> },
};

const formatRupiah = (n: number) =>
  `Rp ${Number(n || 0).toLocaleString("id-ID")}`;

const PAGE_KEYWORD_ALIASES: Record<string, string> = {
  [ROUTES.admin.pengaturan]: "setting settings konfigurasi qris barcode level simpanan profil koperasi",
  [ROUTES.admin.auditLog]: "log aktivitas riwayat history jejak audit",
  [ROUTES.admin.pengguna.root]: "user akun login staf petugas pengguna",
  [ROUTES.admin.peran]: "role jabatan pengurus peran",
  [ROUTES.admin.hakAkses]: "permission otorisasi akses hak akses",
  [ROUTES.admin.konten.hero]: "cms landing page beranda hero banner",
  [ROUTES.admin.konten.gallery]: "cms foto kegiatan gambar galeri",
  [ROUTES.admin.konten.services]: "cms produk layanan koperasi",
  [ROUTES.admin.konten.contact]: "cms alamat whatsapp email telepon lokasi peta",
  [ROUTES.admin.konten.faqs]: "cms pertanyaan bantuan tanya jawab",
  [ROUTES.admin.konten.media]: "cms logo ikon media gambar identitas",
  [ROUTES.admin.konten.about]: "cms profil tentang misi visi koperasi",
  [ROUTES.admin.konten.officers]: "cms struktur pengurus koperasi",
  [ROUTES.admin.akuntansi.jurnal.root]: "jurnal umum akuntansi pembukuan",
  [ROUTES.admin.akuntansi.neracaSaldo]: "trial balance neraca saldo",
  [ROUTES.admin.akuntansi.akun]: "coa chart of accounts bagan akun",
};

function scoreTextMatch(
  value: string | number | null | undefined,
  queryLower: string,
): number {
  if (value === undefined || value === null || !queryLower) return 0;
  const text = String(value).trim().toLowerCase();
  if (!text) return 0;
  if (text === queryLower) return 100;
  if (text.startsWith(queryLower)) return 85;
  const words = text.split(/[\s\-_/·•—]+/).filter(Boolean);
  if (words.some((w) => w === queryLower)) return 75;
  if (words.some((w) => w.startsWith(queryLower))) return 60;
  if (text.includes(queryLower)) return 40;
  return 0;
}

interface SearchablePageItem {
  id: string;
  label: string;
  subtitle: string;
  keywords: string;
  path: string;
  icon: React.ReactNode;
}

interface ScoredResultItem {
  item: ResultItem;
  score: number;
}

const Highlight: React.FC<{ text: string; query: string }> = ({
  text,
  query,
}) => {
  if (!query) return <>{text}</>;
  const idx = text.toLowerCase().indexOf(query.toLowerCase());
  if (idx === -1) return <>{text}</>;
  return (
    <>
      {text.slice(0, idx)}
      <mark className="bg-[#E8F7F1] text-[#09A46E] font-bold px-0.5 rounded">
        {text.slice(idx, idx + query.length)}
      </mark>
      {text.slice(idx + query.length)}
    </>
  );
};

const getModuleIcon = (to: string) => {
  if (to.includes("dashboard")) return <LayoutGrid size={15} />;
  if (to.includes("keanggotaan") || to.includes("pengguna")) {
    return <Users size={15} />;
  }
  if (to.includes("simpanan")) return <Wallet size={15} />;
  if (to.includes("pinjaman")) return <Coins size={15} />;
  if (to.includes("keuangan")) return <BookOpen size={15} />;
  if (to.includes("persediaan")) return <Boxes size={15} />;
  if (to.includes("inventaris")) return <Building2 size={15} />;
  if (to.includes("akuntansi")) return <FileSpreadsheet size={15} />;
  if (to.includes("laporan") || to.includes("shu")) {
    return <Briefcase size={15} />;
  }
  if (to.includes("konten")) return <Globe size={15} />;
  if (
    to.includes("audit") ||
    to.includes("hak-akses") ||
    to.includes("peran")
  ) {
    return <ShieldCheck size={15} />;
  }
  return <Settings size={15} />;
};

export const GlobalSearchModal: React.FC<GlobalSearchModalProps> = ({
  isOpen,
  onClose,
  onOpenProfile,
}) => {
  const dispatch = useAppDispatch();
  const navigate = useNavigate();
  const location = useLocation();
  const currentUser = useAppSelector((state) => state.autentikasi.currentUser);
  const members = useAppSelector((state) => state.anggota.allItems);
  const loans = useAppSelector((state) => state.pinjaman.allItems);
  const savings = useAppSelector((state) => state.simpanan.allItems);
  const keuanganTxs = useAppSelector((state) => state.keuangan.transactions);
  const legacyCashTxs = useAppSelector(
    (state) => state.keuangan.cashTransactions,
  );
  const penggunaItems = useAppSelector((state) => state.pengguna.items);

  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<FilterKey>("all");
  const [activeIndex, setActiveIndex] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);
  const listRef = useRef<HTMLDivElement>(null);
  const preloadedOpenRef = useRef(false);

  const q = query.trim().toLowerCase();

  useEffect(() => {
    if (isOpen) {
      setQuery("");
      setFilter("all");
      setActiveIndex(0);
      setTimeout(() => inputRef.current?.focus(), 40);
    } else {
      preloadedOpenRef.current = false;
    }
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen || preloadedOpenRef.current) return;
    preloadedOpenRef.current = true;

    // Pastikan data modul utama tersedia saat pencarian dibuka dari halaman mana pun (mis. /admin/pengaturan)
    void dispatch(fetchAnggota());
    void dispatch(fetchPinjaman());
    void dispatch(fetchSimpanan());
    if (!Array.isArray(keuanganTxs) || keuanganTxs.length === 0) {
      void dispatch(fetchKeuanganTransaksi());
    }
    if (
      (!Array.isArray(penggunaItems) || penggunaItems.length === 0) &&
      (!currentUser || canAccess(ROUTES.admin.pengguna.root, currentUser.role))
    ) {
      void dispatch(fetchManagedPengguna());
    }
  }, [isOpen, dispatch, currentUser, keuanganTxs, penggunaItems]);

  const menuItems: GlobalSearchMenuItem[] = useMemo(() => {
    const safeMembers = Array.isArray(members) ? members : [];
    const safeLoans = Array.isArray(loans) ? loans : [];
    const safeSavings = Array.isArray(savings) ? savings : [];

    const pendingMembers = safeMembers.filter((m: any) =>
      [
        "menunggu_verifikasi",
        "menunggu_sp",
        "pending_verification",
        "payment_pending",
      ].includes(String(m.status_keanggotaan ?? m.status ?? "").toLowerCase()),
    ).length;

    const pendingSavings = safeSavings.filter((s: any) =>
      ["menunggu", "pending", "pending_verifikasi"].includes(
        String(s.status ?? "").toLowerCase(),
      ),
    ).length;

    const pendingLoans = safeLoans.filter((l: any) =>
      [
        "diajukan",
        "disetujui",
        "submitted",
        "under_review",
        "verified_bendahara",
        "approved_ketua",
      ].includes(String(l.status ?? "").toLowerCase()),
    ).length;

    return ADMIN_MENU.filter(
      (item) => !currentUser || canAccess(item.to, currentUser.role),
    ).map((item) => {
      let badgeCount: number | undefined;
      if (item.to === ROUTES.admin.keanggotaan.root && pendingMembers > 0) {
        badgeCount = pendingMembers;
      } else if (item.to === ROUTES.admin.simpanan.root && pendingSavings > 0) {
        badgeCount = pendingSavings;
      } else if (item.to === ROUTES.admin.pinjaman.root && pendingLoans > 0) {
        badgeCount = pendingLoans;
      }

      return {
        id: item.to,
        label: item.label,
        shortLabel: item.label,
        icon: getModuleIcon(item.to),
        path: item.to,
        badgeCount,
      };
    });
  }, [currentUser, members, loans, savings]);

  const searchablePages: SearchablePageItem[] = useMemo(() => {
    const byPath = new Map<string, SearchablePageItem>();
    const isAllowed = (to: string) =>
      !currentUser || canAccess(to, currentUser.role);

    const registerPage = (
      to: string,
      label: string,
      subtitle: string,
      extraKeywords = "",
      preferLabel = false,
    ) => {
      if (!isAllowed(to)) return;
      const existing = byPath.get(to);
      const alias = PAGE_KEYWORD_ALIASES[to] ?? "";
      const mergedKeywords = [
        existing?.keywords ?? "",
        label,
        subtitle,
        to,
        alias,
        extraKeywords,
      ]
        .filter(Boolean)
        .join(" ");

      if (!existing || preferLabel) {
        byPath.set(to, {
          id: to,
          label,
          subtitle,
          keywords: mergedKeywords,
          path: to,
          icon: getModuleIcon(to),
        });
      } else {
        existing.keywords = mergedKeywords;
      }
    };

    for (const item of ADMIN_MENU) {
      registerPage(item.to, item.label, `Modul Utama • ${item.label}`);
    }

    for (const sysItem of SYSTEM_NAV_ITEMS) {
      registerPage(
        sysItem.to,
        sysItem.label,
        `Sistem & Konfigurasi • ${sysItem.label}`,
        "sistem",
        true,
      );
    }

    const genericSubLabels = new Set([
      "Ringkasan",
      "Transaksi",
      "Jenis",
      "Aturan",
      "Laporan",
      "Pengaturan",
      "Rekening",
    ]);

    for (const group of SECTION_NAV) {
      const parentMenu = ADMIN_MENU.find(
        (m) => m.to === group.prefix || m.to.startsWith(`${group.prefix}/`),
      );
      const parentLabel = parentMenu?.label || "Navigasi";

      for (const sub of group.items) {
        const alreadyExists = byPath.has(sub.to);
        const displayLabel =
          !alreadyExists &&
          genericSubLabels.has(sub.label) &&
          !sub.label.toLowerCase().includes(parentLabel.toLowerCase())
            ? `${parentLabel} — ${sub.label}`
            : sub.label;

        registerPage(
          sub.to,
          displayLabel,
          `${parentLabel} • ${sub.label}`,
          `${parentLabel} ${sub.label}`,
          alreadyExists,
        );
      }
    }

    return Array.from(byPath.values());
  }, [currentUser]);

  const { grouped, sortedCategoryOrder } = useMemo<{
    grouped: Record<ResultCategory, ResultItem[]>;
    sortedCategoryOrder: ResultCategory[];
  }>(() => {
    const defaultOrder: ResultCategory[] = [
      "modules",
      "members",
      "loans",
      "savings",
      "cash",
    ];
    const empty: Record<ResultCategory, ResultItem[]> = {
      modules: [],
      members: [],
      loans: [],
      savings: [],
      cash: [],
    };
    if (!q) return { grouped: empty, sortedCategoryOrder: defaultOrder };

    const rankAndSlice = (scored: ScoredResultItem[], limit = 8): ResultItem[] =>
      scored
        .sort((a, b) => b.score - a.score)
        .slice(0, limit)
        .map((entry) => entry.item);

    const bestScore = (fields: Array<{ v: string | number | null | undefined; boost?: number }>) => {
      let max = 0;
      for (const f of fields) {
        const base = scoreTextMatch(f.v, q);
        if (base > 0) {
          max = Math.max(max, base + (f.boost ?? 0));
        }
      }
      return max;
    };

    // 1. Modul, Sub-menu & Akun Pengurus/Pengguna
    const scoredModules: ScoredResultItem[] = [];
    for (const p of searchablePages) {
      const score = bestScore([
        { v: p.label, boost: 20 },
        { v: p.path, boost: 5 },
        { v: p.subtitle, boost: 0 },
        { v: p.keywords, boost: -10 },
      ]);
      if (score > 0) {
        scoredModules.push({
          score,
          item: {
            key: `mod-${p.id}`,
            category: "modules",
            title: p.label,
            subtitle: `Buka ${p.subtitle} (${p.path})`,
            icon: p.icon,
            iconClass: "bg-[#E8F7F1] text-[#09A46E]",
            target: p.path,
          },
        });
      }
    }

    if (
      Array.isArray(penggunaItems) &&
      (!currentUser || canAccess(ROUTES.admin.pengguna.root, currentUser.role))
    ) {
      for (const u of penggunaItems as any[]) {
        const uid = u.id ?? u.id_pengguna;
        const uname = u.fullName || u.nama_lengkap || u.name || u.email || "Pengguna";
        const urole = u.role || u.peran?.nama || "";
        const score = bestScore([
          { v: uname, boost: 10 },
          { v: u.email, boost: 8 },
          { v: urole, boost: 0 },
        ]);
        if (score > 0 && uid) {
          scoredModules.push({
            score,
            item: {
              key: `usr-${uid}`,
              category: "modules",
              title: `${uname} (Akun Sistem)`,
              subtitle: `${u.email || "-"} • Peran: ${String(urole || "-").toUpperCase()}`,
              icon: <ShieldCheck size={15} />,
              iconClass: "bg-[#E8F7F1] text-[#09A46E]",
              target: ROUTES.admin.pengguna.detail.replace(":id", String(uid)),
            },
          });
        }
      }
    }
    empty.modules = rankAndSlice(scoredModules, 8);

    // 2. Data Anggota
    const safeMembers = Array.isArray(members) ? members : [];
    const scoredMembers: ScoredResultItem[] = [];
    for (const m of safeMembers as any[]) {
      const name = m.nama_lengkap || m.fullName || "Anggota";
      const num = m.nomor_anggota || m.nomor_register || m.memberNumber || "No-ID";
      const phone = m.no_hp ?? m.nomor_telepon ?? m.phone;
      const score = bestScore([
        { v: name, boost: 15 },
        { v: num, boost: 20 },
        { v: m.nik, boost: 18 },
        { v: m.email, boost: 10 },
        { v: phone, boost: 5 },
      ]);
      if (score > 0) {
        const memberId = m.id_anggota ?? m.id;
        const st = String(m.status_keanggotaan ?? m.status ?? "calon").toLowerCase();
        const isActive = st === "aktif" || st === "active";
        scoredMembers.push({
          score,
          item: {
            key: `mem-${memberId ?? num}`,
            category: "members",
            title: name,
            subtitle: (
              <span className="flex items-center gap-1.5 font-mono text-[11px]">
                <span className="text-[#09A46E] font-bold">{num}</span>
                <span className="text-[#D1D5DB]">•</span>
                <span className="text-[#6B7280]">NIK: {m.nik || "-"}</span>
              </span>
            ),
            icon: (
              <span className="text-xs font-bold">
                {String(name).charAt(0).toUpperCase()}
              </span>
            ),
            iconClass: "bg-[#E8F7F1] text-[#09A46E] rounded-full",
            trailing: (
              <span
                className={`text-[10px] font-bold px-2 py-0.5 rounded-full ${
                  isActive
                    ? "bg-[#E8F7F1] text-[#09A46E]"
                    : "bg-amber-50 text-amber-700"
                }`}
              >
                {isActive ? "Aktif" : st.replaceAll("_", " ")}
              </span>
            ),
            target: memberId
              ? ROUTES.admin.keanggotaan.detail.replace(":id", String(memberId))
              : ROUTES.admin.keanggotaan.root,
          },
        });
      }
    }
    empty.members = rankAndSlice(scoredMembers, 8);

    // 3. Pinjaman & Pembiayaan
    const safeLoans = Array.isArray(loans) ? loans : [];
    const scoredLoans: ScoredResultItem[] = [];
    for (const l of safeLoans as any[]) {
      const loanId = l.id_pinjaman ?? l.id;
      const loanNo = l.nomor_pengajuan || l.loanNumber || `PINJ-${loanId}`;
      const name =
        l.anggota?.nama_lengkap || l.memberName || l.nama_anggota || "Anggota";
      const memberNo = l.anggota?.nomor_anggota || l.memberNumber || "";
      const purpose = l.tujuan || l.purpose || "";
      const score = bestScore([
        { v: loanNo, boost: 22 },
        { v: name, boost: 12 },
        { v: memberNo, boost: 10 },
        { v: purpose, boost: 0 },
      ]);
      if (score > 0) {
        const amount = Number(
          l.jumlah_pokok_disetujui ??
            l.jumlah_pokok_pengajuan ??
            l.principalAmount ??
            0,
        );
        scoredLoans.push({
          score,
          item: {
            key: `loan-${loanId ?? loanNo}`,
            category: "loans",
            title: `${name} · ${loanNo}`,
            subtitle: (
              <span className="flex items-center gap-1.5 font-mono text-[11px]">
                <span className="text-[#09A46E] font-bold">{loanNo}</span>
                <span className="text-[#D1D5DB]">•</span>
                <span className="text-[#6B7280]">{formatRupiah(amount)}</span>
              </span>
            ),
            icon: <Coins size={16} />,
            iconClass: "bg-blue-50 text-blue-600",
            trailing: (
              <span className="text-[10px] font-bold font-mono px-2 py-0.5 rounded-full bg-[#F2F6F4] text-[#526158] uppercase">
                {String(l.status || "-").replaceAll("_", " ")}
              </span>
            ),
            target: loanId
              ? ROUTES.admin.pinjaman.detail.replace(":id", String(loanId))
              : ROUTES.admin.pinjaman.root,
          },
        });
      }
    }
    empty.loans = rankAndSlice(scoredLoans, 8);

    // 4. Simpanan Anggota
    const safeSavings = Array.isArray(savings) ? savings : [];
    const scoredSavings: ScoredResultItem[] = [];
    for (const s of safeSavings as any[]) {
      const txId = s.id_transaksi_simpanan ?? s.id;
      const name =
        s.anggota?.nama_lengkap || s.memberName || s.nama_anggota || "Anggota";
      const memberNo = s.anggota?.nomor_anggota || s.memberNumber || "";
      const tipe =
        s.simpanan?.jenis_simpanan?.nama ||
        s.simpanan?.jenis_simpanan?.kode ||
        (typeof s.jenis_simpanan === "string"
          ? s.jenis_simpanan
          : s.jenis_simpanan?.nama) ||
        s.type ||
        "SIMPANAN";
      const ref =
        s.referenceNumber ||
        s.nomor_referensi ||
        (txId ? `TRX-${String(txId).padStart(5, "0")}` : `SIMP-${txId}`);
      const accountNo = s.simpanan?.nomor_rekening_simpanan || "";

      const score = bestScore([
        { v: ref, boost: 22 },
        { v: name, boost: 12 },
        { v: accountNo, boost: 12 },
        { v: memberNo, boost: 10 },
        { v: tipe, boost: 0 },
      ]);
      if (score > 0) {
        const nominal = Number(s.amount ?? s.nominal ?? 0);
        scoredSavings.push({
          score,
          item: {
            key: `sav-${txId ?? ref}`,
            category: "savings",
            title: `${name} · ${tipe}`,
            subtitle: (
              <span className="flex items-center gap-1.5 font-mono text-[11px]">
                <span className="text-[#09A46E] font-bold">{ref}</span>
                <span className="text-[#D1D5DB]">•</span>
                <span className="text-[#6B7280]">{formatRupiah(nominal)}</span>
              </span>
            ),
            icon: <Wallet size={16} />,
            iconClass: "bg-[#E8F7F1] text-[#09A46E]",
            trailing: (
              <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-[#E8F7F1] text-[#09A46E] uppercase">
                {s.status || "DITERIMA"}
              </span>
            ),
            target: txId
              ? ROUTES.admin.simpanan.transaksi.detail.replace(":id", String(txId))
              : ROUTES.admin.simpanan.transaksi.root,
          },
        });
      }
    }
    empty.savings = rankAndSlice(scoredSavings, 8);

    // 5. Buku Kas & Jurnal
    const usingFinanceTx = Array.isArray(keuanganTxs) && keuanganTxs.length > 0;
    const cashList = usingFinanceTx
      ? keuanganTxs
      : Array.isArray(legacyCashTxs)
        ? legacyCashTxs
        : [];

    const scoredCash: ScoredResultItem[] = [];
    for (const c of cashList as any[]) {
      const cashId = c.id ?? c.id_transaksi_keuangan;
      const ref = c.referenceNumber || c.nomor_transaksi || `TRX-${cashId}`;
      const desc = c.description || c.deskripsi || "Transaksi Kas Koperasi";
      const categoryName = c.categoryName || c.kategori?.nama || "";
      const accountName = c.cashBankAccountName || c.akun_kas?.nama || "";
      const score = bestScore([
        { v: ref, boost: 22 },
        { v: desc, boost: 10 },
        { v: c.recipientOrVendor, boost: 8 },
        { v: categoryName, boost: 0 },
        { v: accountName, boost: 0 },
      ]);
      if (score > 0) {
        const dir = String(
          c.direction ?? c.type ?? c.arah_transaksi ?? "",
        ).toUpperCase();
        const isIncome = dir === "INCOME" || dir === "MASUK";
        const amt = Number(c.amount ?? c.nominal ?? 0);
        scoredCash.push({
          score,
          item: {
            key: `cash-${cashId ?? ref}`,
            category: "cash",
            title: desc,
            subtitle: (
              <span className="flex items-center gap-1.5 font-mono text-[11px]">
                <span className="font-bold text-[#17211C]">{ref}</span>
                {c.date && (
                  <>
                    <span className="text-[#D1D5DB]">•</span>
                    <span className="text-[#6B7280]">{c.date}</span>
                  </>
                )}
              </span>
            ),
            icon: isIncome ? (
              <ArrowDownLeft size={16} />
            ) : (
              <ArrowUpRight size={16} />
            ),
            iconClass: isIncome
              ? "bg-[#E8F7F1] text-[#09A46E]"
              : "bg-red-50 text-red-600",
            trailing: (
              <span
                className={`text-[11px] font-bold font-mono px-2 py-0.5 rounded-lg ${
                  isIncome
                    ? "bg-[#E8F7F1] text-[#09A46E]"
                    : "bg-red-50 text-red-700"
                }`}
              >
                {isIncome ? "+" : "−"}
                {formatRupiah(amt)}
              </span>
            ),
            target:
              usingFinanceTx && cashId
                ? ROUTES.admin.keuangan.transaksi.detail.replace(":id", String(cashId))
                : ROUTES.admin.keuangan.transaksi.root,
          },
        });
      }
    }
    empty.cash = rankAndSlice(scoredCash, 8);

    const catMaxScore: Record<ResultCategory, number> = {
      modules: scoredModules[0]?.score ?? 0,
      members: scoredMembers[0]?.score ?? 0,
      loans: scoredLoans[0]?.score ?? 0,
      savings: scoredSavings[0]?.score ?? 0,
      cash: scoredCash[0]?.score ?? 0,
    };

    const sortedCategoryOrder = [...defaultOrder].sort((a, b) => {
      const diff = catMaxScore[b] - catMaxScore[a];
      if (diff !== 0) return diff;
      return defaultOrder.indexOf(a) - defaultOrder.indexOf(b);
    });

    return { grouped: empty, sortedCategoryOrder };
  }, [
    q,
    searchablePages,
    penggunaItems,
    currentUser,
    members,
    loans,
    savings,
    keuanganTxs,
    legacyCashTxs,
  ]);

  const categoryOrder = sortedCategoryOrder;
  const visibleCategories = categoryOrder.filter(
    (c) => grouped[c].length > 0 && (filter === "all" || filter === c),
  );
  const flatResults = visibleCategories.flatMap((c) => grouped[c]);
  const safeActiveIndex =
    flatResults.length > 0
      ? Math.min(activeIndex, flatResults.length - 1)
      : 0;
  const totalCount = categoryOrder.reduce(
    (sum, c) => sum + grouped[c].length,
    0,
  );

  useEffect(() => {
    setActiveIndex(0);
  }, [q, filter]);

  useEffect(() => {
    const el = listRef.current?.querySelector<HTMLElement>(
      `[data-index="${safeActiveIndex}"]`,
    );
    el?.scrollIntoView({ block: "nearest" });
  }, [safeActiveIndex]);

  const openItem = (item: ResultItem) => {
    navigate(item.target);
    onClose();
  };

  useEffect(() => {
    if (!isOpen) return;
    const handleGlobalKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        e.preventDefault();
        onClose();
      }
    };
    window.addEventListener("keydown", handleGlobalKey);
    return () => window.removeEventListener("keydown", handleGlobalKey);
  }, [isOpen, onClose]);

  const openPrimaryResult = () => {
    if (flatResults.length > 0) {
      const item = flatResults[safeActiveIndex] ?? flatResults[0];
      if (item) openItem(item);
      return;
    }
    if (!q && menuItems.length > 0) {
      navigate(menuItems[0].path);
      onClose();
    }
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.nativeEvent.isComposing) return;
    if (e.key === "ArrowDown") {
      if (!flatResults.length) return;
      e.preventDefault();
      setActiveIndex((i) => (i + 1) % flatResults.length);
    } else if (e.key === "ArrowUp") {
      if (!flatResults.length) return;
      e.preventDefault();
      setActiveIndex((i) => (i - 1 + flatResults.length) % flatResults.length);
    } else if (e.key === "Enter") {
      e.preventDefault();
      openPrimaryResult();
    }
  };

  if (!isOpen) return null;

  const filterChips: { key: FilterKey; label: string; count: number }[] = [
    { key: "all", label: "Semua", count: totalCount },
    ...categoryOrder.map((c) => ({
      key: c as FilterKey,
      label: CATEGORY_META[c].label,
      count: grouped[c].length,
    })),
  ];

  let runningIndex = -1;

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-label="Pencarian Terpadu Koperasi"
      className="fixed inset-0 z-[999] flex items-start justify-center pt-10 sm:pt-16 p-3 sm:p-4"
    >
      {/* Backdrop */}
      <div
        className="fixed inset-0 bg-black/50 backdrop-blur-[2px] transition-opacity"
        onClick={onClose}
        aria-hidden="true"
      />

      {/* Modal Container */}
      <div
        className="relative w-full max-w-2xl bg-white rounded-2xl shadow-2xl border border-[#DCE3DE] flex flex-col overflow-hidden max-h-[86vh] z-10 outline-none"
        onClick={(e) => e.stopPropagation()}
        onKeyDown={handleKeyDown}
      >
        {/* ─── 1. Modal Top Bar ─── */}
        <div className="px-4 sm:px-6 py-3.5 border-b border-[#DCE3DE] bg-[#F8FAF7] flex items-center justify-between shrink-0">
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="w-8 h-8 rounded-xl bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center shrink-0 border border-[#09A46E]/20">
              <Search size={16} />
            </div>
            <div className="min-w-0">
              <h3 className="text-sm sm:text-base font-bold text-[#17211C] leading-snug truncate">
                Pencarian Terpadu Koperasi
              </h3>
              <p className="text-[11px] text-[#526158] leading-tight truncate">
                Akses instan modul, anggota, pinjaman, simpanan &amp; kas
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="w-8 h-8 rounded-xl text-[#7A857F] hover:text-[#17211C] hover:bg-stone-200/60 flex items-center justify-center transition-colors cursor-pointer shrink-0"
            title="Tutup (ESC)"
            aria-label="Tutup pencarian"
          >
            <X size={16} />
          </button>
        </div>

        {/* ─── 2. Search Input Bar ─── */}
        <form
          onSubmit={(e) => {
            e.preventDefault();
            openPrimaryResult();
          }}
          className="px-4 sm:px-6 py-3 bg-white border-b border-[#E4EDE8] flex items-center gap-3 shrink-0"
        >
          <Search size={18} className="text-[#09A46E] shrink-0" />
          <input
            ref={inputRef}
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            onKeyDown={handleKeyDown}
            placeholder="Ketik halaman (mis. Pengaturan), nama anggota, NIK, nomor pinjaman, atau referensi kas..."
            className="flex-1 min-w-0 bg-transparent text-sm sm:text-[15px] font-semibold text-[#17211C] placeholder:text-[#9CA3AF] placeholder:font-normal focus:outline-hidden py-1"
          />
          {query ? (
            <button
              type="button"
              onClick={() => {
                setQuery("");
                inputRef.current?.focus();
              }}
              className="w-6 h-6 rounded-full bg-[#F2F6F4] hover:bg-[#E4EDE8] text-[#526158] flex items-center justify-center cursor-pointer transition-colors shrink-0"
              title="Hapus ketikan"
            >
              <X size={12} />
            </button>
          ) : (
            <kbd className="hidden sm:inline-flex items-center px-2 py-0.5 rounded-md bg-[#F8FAF7] border border-[#DCE3DE] text-[10px] font-mono font-bold text-[#6B7280] shrink-0">
              ESC
            </kbd>
          )}
        </form>

        {/* ─── 3. Filter Chips ─── */}
        {q && (
          <div className="px-4 sm:px-6 py-2.5 bg-[#F8FAF7] border-b border-[#E4EDE8] flex items-center gap-1.5 overflow-x-auto [scrollbar-width:none] [&::-webkit-scrollbar]:hidden shrink-0">
            {filterChips.map((chip) => {
              const active = filter === chip.key;
              const disabled = chip.key !== "all" && chip.count === 0;
              return (
                <button
                  key={chip.key}
                  type="button"
                  disabled={disabled}
                  onClick={() => setFilter(chip.key)}
                  className={`px-3 py-1 rounded-full text-xs font-semibold whitespace-nowrap flex items-center gap-1.5 transition-all cursor-pointer ${
                    active
                      ? "bg-[#09A46E] text-white font-bold shadow-xs shadow-[#09A46E]/20"
                      : disabled
                        ? "text-[#9CA3AF] opacity-50 cursor-not-allowed"
                        : "bg-white text-[#526158] hover:text-[#17211C] hover:bg-[#E8F7F1] border border-[#DCE3DE]"
                  }`}
                >
                  <span>{chip.label}</span>
                  <span
                    className={`min-w-4 h-4 px-1 rounded-full text-[9px] font-bold flex items-center justify-center ${
                      active
                        ? "bg-white text-[#09A46E]"
                        : "bg-[#F2F6F4] text-[#6B7280]"
                    }`}
                  >
                    {chip.count}
                  </span>
                </button>
              );
            })}
          </div>
        )}

        {/* ─── 4. Modal Body ─── */}
        <div
          ref={listRef}
          className="flex-1 overflow-y-auto px-4 sm:px-6 py-4 space-y-4 bg-white"
        >
          {!q ? (
            <div className="space-y-4">
              <div>
                <div className="flex items-center justify-between mb-2.5 px-0.5">
                  <div className="flex items-center gap-2">
                    <span className="w-1 h-3.5 rounded-full bg-[#09A46E]" />
                    <h4 className="text-xs font-bold uppercase tracking-wider text-[#526158]">
                      Akses Cepat Modul Utama
                    </h4>
                  </div>
                  <span className="text-[11px] font-bold text-[#09A46E] bg-[#E8F7F1] px-2 py-0.5 rounded-full border border-[#09A46E]/20">
                    {menuItems.length} Modul
                  </span>
                </div>

                <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                  {menuItems.map((item) => {
                    const active =
                      location.pathname === item.path ||
                      location.pathname.startsWith(`${item.path}/`);
                    return (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => {
                          navigate(item.path);
                          onClose();
                        }}
                        className={`p-2.5 rounded-xl border text-left transition-all cursor-pointer flex items-center gap-2.5 min-w-0 ${
                          active
                            ? "bg-[#E8F7F1] border-[#09A46E] text-[#09A46E] font-bold shadow-xs"
                            : "bg-white border-[#E4EDE8] hover:border-[#09A46E]/40 hover:bg-[#F8FAF7] text-[#17211C]"
                        }`}
                      >
                        <div
                          className={`w-8 h-8 rounded-lg flex items-center justify-center shrink-0 transition-colors ${
                            active
                              ? "bg-[#09A46E] text-white"
                              : "bg-[#F2F6F4] text-[#09A46E]"
                          }`}
                        >
                          {item.icon}
                        </div>
                        <div className="min-w-0 flex-1">
                          <div
                            className={`text-xs font-bold truncate ${
                              active ? "text-[#09A46E]" : "text-[#17211C]"
                            }`}
                          >
                            {item.shortLabel}
                          </div>
                          <div className="text-[10px] text-[#6B7280] truncate">
                            Modul {item.shortLabel}
                          </div>
                        </div>
                        {item.badgeCount ? (
                          <span className="min-w-4 h-4 px-1 rounded-full bg-[#09A46E] text-white text-[9px] font-bold flex items-center justify-center shrink-0">
                            {item.badgeCount}
                          </span>
                        ) : null}
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Card Bawah: Pengaturan Profil & Tips Pencarian */}
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5 pt-1">
                {onOpenProfile && (
                  <button
                    type="button"
                    onClick={() => {
                      onOpenProfile();
                      onClose();
                    }}
                    className="bg-white rounded-xl border border-[#E4EDE8] p-3 flex items-center gap-3 text-left hover:border-[#09A46E]/40 hover:bg-[#F8FAF7] transition-all cursor-pointer group"
                  >
                    <div className="w-8 h-8 rounded-lg bg-[#E8F7F1] text-[#09A46E] flex items-center justify-center shrink-0 group-hover:bg-[#09A46E] group-hover:text-white transition-colors">
                      <Settings size={16} />
                    </div>
                    <div className="min-w-0 flex-1">
                      <div className="text-xs font-bold text-[#17211C]">
                        Pengaturan Profil &amp; Akun
                      </div>
                      <div className="text-[10px] text-[#6B7280]">
                        Kata sandi, foto &amp; kontak
                      </div>
                    </div>
                    <ArrowRight
                      size={14}
                      className="text-[#9CA3AF] group-hover:text-[#09A46E] group-hover:translate-x-0.5 transition-all"
                    />
                  </button>
                )}

                <div
                  className={`bg-[#E8F7F1]/70 rounded-xl border border-[#09A46E]/20 p-3 flex items-start gap-2.5 ${
                    !onOpenProfile ? "sm:col-span-2" : ""
                  }`}
                >
                  <div className="w-8 h-8 rounded-lg bg-white text-[#09A46E] flex items-center justify-center shrink-0 border border-[#09A46E]/20">
                    <Sparkles size={16} />
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="text-xs font-bold text-[#09A46E]">
                      Tips Pencarian Cepat
                    </div>
                    <p className="text-[10px] text-[#526158] leading-relaxed mt-0.5">
                      Ketik nama anggota, NIK, atau kode unik seperti{" "}
                      <code className="bg-white px-1 py-0.5 rounded text-[10px] font-mono font-bold text-[#09A46E] border border-[#09A46E]/20">
                        PINJ-
                      </code>{" "}
                      atau{" "}
                      <code className="bg-white px-1 py-0.5 rounded text-[10px] font-mono font-bold text-[#09A46E] border border-[#09A46E]/20">
                        AGT-
                      </code>
                    </p>
                  </div>
                </div>
              </div>
            </div>
          ) : flatResults.length === 0 ? (
            <div className="py-12 text-center text-[#6B7280]">
              <div className="w-12 h-12 mx-auto rounded-full bg-[#F2F6F4] text-[#9CA3AF] flex items-center justify-center mb-3">
                <Search size={22} />
              </div>
              <p className="text-sm font-bold text-[#17211C]">
                Tidak ditemukan hasil
              </p>
              <p className="text-xs mt-1 text-[#6B7280]">
                Tidak ada data yang cocok dengan “
                <span className="font-semibold text-[#17211C]">{query}</span>”.
                Coba kata kunci lain.
              </p>
            </div>
          ) : (
            <div className="space-y-4">
              {visibleCategories.map((cat) => (
                <div key={cat} className="space-y-1.5">
                  <div className="flex items-center justify-between px-1">
                    <div className="flex items-center gap-2">
                      <span className="w-1 h-3.5 rounded-full bg-[#09A46E]" />
                      <span className="text-[#09A46E]">
                        {CATEGORY_META[cat].icon}
                      </span>
                      <h4 className="text-xs font-bold uppercase tracking-wider text-[#526158]">
                        {CATEGORY_META[cat].label}
                      </h4>
                    </div>
                    <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-[#E8F7F1] text-[#09A46E]">
                      {grouped[cat].length}
                    </span>
                  </div>

                  <div className="space-y-1">
                    {grouped[cat].map((item) => {
                      runningIndex += 1;
                      const idx = runningIndex;
                      const active = idx === safeActiveIndex;
                      return (
                        <button
                          key={item.key}
                          type="button"
                          data-index={idx}
                          onMouseEnter={() => setActiveIndex(idx)}
                          onClick={() => openItem(item)}
                          className={`w-full p-2.5 sm:p-3 rounded-xl border text-left transition-all cursor-pointer flex items-center justify-between gap-3 ${
                            active
                              ? "bg-[#E8F7F1]/80 border-[#09A46E] shadow-2xs"
                              : "bg-white border-[#E4EDE8] hover:border-[#09A46E]/40 hover:bg-[#F8FAF7]"
                          }`}
                        >
                          <div className="flex items-center gap-3 min-w-0">
                            <div
                              className={`w-8 h-8 rounded-lg flex items-center justify-center shrink-0 ${item.iconClass}`}
                            >
                              {item.icon}
                            </div>
                            <div className="min-w-0">
                              <div
                                className={`text-xs sm:text-sm font-bold truncate ${
                                  active ? "text-[#09A46E]" : "text-[#17211C]"
                                }`}
                              >
                                <Highlight text={item.title} query={q} />
                              </div>
                              <div className="text-[11px] text-[#6B7280] flex items-center gap-2 truncate mt-0.5">
                                {item.subtitle}
                              </div>
                            </div>
                          </div>
                          <div className="flex items-center gap-2 shrink-0">
                            {item.trailing}
                            {active ? (
                              <span className="w-5 h-5 rounded-md bg-[#09A46E] text-white flex items-center justify-center">
                                <CornerDownLeft size={12} />
                              </span>
                            ) : (
                              <ArrowRight
                                size={14}
                                className="text-[#9CA3AF]"
                              />
                            )}
                          </div>
                        </button>
                      );
                    })}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        {/* ─── 5. Modal Footer ─── */}
        <div className="px-4 sm:px-6 py-2.5 bg-[#F8FAF7] border-t border-[#DCE3DE] flex items-center justify-between text-xs text-[#526158] shrink-0">
          <div className="text-[11px] truncate">
            {q ? (
              <span>
                Ditemukan{" "}
                <strong className="text-[#09A46E] font-bold">
                  {totalCount}
                </strong>{" "}
                hasil
              </span>
            ) : (
              <span>Pencarian cepat terintegrasi seluruh data koperasi</span>
            )}
          </div>
          <div className="hidden sm:flex items-center gap-3 text-[10px] text-[#6B7280]">
            <span className="flex items-center gap-1">
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">
                ↑
              </kbd>
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">
                ↓
              </kbd>
              <span>pilih</span>
            </span>
            <span className="flex items-center gap-1">
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">
                Enter
              </kbd>
              <span>buka</span>
            </span>
            <span className="flex items-center gap-1">
              <kbd className="px-1.5 py-0.5 rounded bg-white border border-[#DCE3DE] font-mono font-bold text-[#17211C]">
                ESC
              </kbd>
              <span>tutup</span>
            </span>
          </div>
        </div>
      </div>
    </div>
  );
};

export default GlobalSearchModal;
