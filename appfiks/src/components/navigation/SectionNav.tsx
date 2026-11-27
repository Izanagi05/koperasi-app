import { useState } from "react";
import { NavLink, useLocation, useNavigate } from "react-router-dom";
import {
  ArrowUpRight,
  BookOpen,
  Boxes,
  Building2,
  Calculator,
  CalendarCheck,
  CheckCircle2,
  Coins,
  FileSpreadsheet,
  FileText,
  HelpCircle,
  Image,
  Images,
  KeyRound,
  LayoutGrid,
  Layers,
  LogOut,
  MapPin,
  Receipt,
  Settings,
  ShieldCheck,
  ShoppingCart,
  Sparkles,
  TrendingUp,
  UserCheck,
  UserPlus,
  Users,
  Wallet,
} from "lucide-react";
import { SECTION_NAV, SYSTEM_NAV_ITEMS } from "@/config/navigation";
import { ROUTES } from "@/config/routes";
import { canAccess } from "@/config/access";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { logoutPengguna } from "@/store/slices/autentikasiSlice";

const getSectionIcon = (label: string) => {
  switch (label) {
    case "Ringkasan":
    case "Ringkasan & Verifikasi":
    case "Ringkasan KPI & Kas":
      return <LayoutGrid size={17} />;
    case "Branding":
      return <Image size={17} />;
    case "Grafik Arus Kas":
    case "Penyusutan":
      return <TrendingUp size={17} />;
    case "Antrean Verifikasi":
    case "Anggota Aktif":
    case "Anggota & Akun":
    case "Penerima":
    case "Pengguna":
      return <Users size={17} />;
    case "Calon":
    case "Calon Anggota":
    case "Pengajuan":
      return <UserPlus size={17} />;
    case "Verifikasi":
    case "Persetujuan":
    case "Peran":
      return <UserCheck size={17} />;
    case "Rekening":
    case "Kas & Bank":
      return <Wallet size={17} />;
    case "Transaksi":
    case "Pembayaran":
      return <Receipt size={17} />;
    case "Jenis":
    case "Skema":
      return <Boxes size={17} />;
    case "Aturan":
    case "Pengaturan":
      return <Settings size={17} />;
    case "Pencairan":
    case "Pemasukan":
    case "Pengeluaran":
      return <Coins size={17} />;
    case "Angsuran":
    case "Angsuran & Pembayaran":
    case "Periode":
      return <CalendarCheck size={17} />;
    case "Perpanjangan":
    case "Mutasi":
      return <ArrowUpRight size={17} />;
    case "Barang":
    case "Daftar":
      return <Boxes size={17} />;
    case "Kategori":
      return <Layers size={17} />;
    case "Pembelian":
    case "Penjualan":
      return <ShoppingCart size={17} />;
    case "Rekap":
    case "Laporan":
    case "PHU":
    case "Neraca":
    case "Arus Kas":
    case "Neraca Saldo":
      return <FileSpreadsheet size={17} />;
    case "Perhitungan":
      return <Calculator size={17} />;
    case "Riwayat Transaksi":
    case "Akun":
    case "Saldo Awal":
    case "Jurnal":
      return <BookOpen size={17} />;
    case "Dokumen":
    case "Cetak":
    case "Audit Log":
      return <FileText size={17} />;
    case "Hero":
      return <Sparkles size={17} />;
    case "Tentang & Misi":
      return <Building2 size={17} />;
    case "Pengurus":
      return <Users size={17} />;
    case "Layanan":
      return <Layers size={17} />;
    case "Galeri":
      return <Images size={17} />;
    case "Kontak":
      return <MapPin size={17} />;
    case "FAQ":
      return <HelpCircle size={17} />;
    case "Potongan":
    case "Hak Akses":
      return <KeyRound size={17} />;
    default:
      return <ShieldCheck size={17} />;
  }
};

interface SectionNavProps {
  onOpenProfile?: () => void;
}

export default function SectionNav({ onOpenProfile }: SectionNavProps) {
  const { pathname } = useLocation();
  const navigate = useNavigate();
  const dispatch = useAppDispatch();
  const pengguna = useAppSelector((state) => state.autentikasi.currentUser);
  const [activeDashAnchor, setActiveDashAnchor] = useState("overview");

  const isDashboard =
    pathname === "/admin" ||
    pathname === "/admin/" ||
    pathname.startsWith("/admin/dashboard");

  const section = SECTION_NAV.find(
    (item) => pathname === item.prefix || pathname.startsWith(`${item.prefix}/`),
  );

  const isSystemPage = [
    ROUTES.admin.pengaturan,
    ROUTES.admin.peran,
    ROUTES.admin.hakAkses,
    ROUTES.admin.auditLog,
    "/admin/sistem",
  ].some((p) => pathname === p || pathname.startsWith(`${p}/`));

  const systemNavItems = [
    { label: "Pengaturan", to: ROUTES.admin.pengaturan },
    { label: "Peran", to: ROUTES.admin.peran },
    { label: "Hak Akses", to: ROUTES.admin.hakAkses },
    { label: "Audit Log", to: ROUTES.admin.auditLog },
  ].filter((item) => !pengguna || canAccess(item.to, pengguna.role));

  const dashboardSubItems = [
    { id: "overview", label: "Ringkasan KPI & Kas", targetId: null },
    {
      id: "analytics",
      label: "Grafik Arus Kas",
      targetId: "dashboard-analytics-chart",
    },
    {
      id: "queues",
      label: "Antrean Verifikasi",
      targetId: "dashboard-queues-section",
    },
    {
      id: "history",
      label: "Riwayat Transaksi",
      targetId: "dashboard-history-table",
    },
  ];

  const handleDashboardJump = (id: string, targetId: string | null) => {
    setActiveDashAnchor(id);
    const lenis = (window as unknown as {
      lenis?: { scrollTo: (target: HTMLElement | number, opts?: { offset?: number }) => void };
    }).lenis;

    if (!targetId) {
      if (lenis?.scrollTo) {
        lenis.scrollTo(0);
      } else {
        window.scrollTo({ top: 0, behavior: "smooth" });
      }
      return;
    }

    const el = document.getElementById(targetId);
    if (el) {
      if (lenis?.scrollTo) {
        lenis.scrollTo(el, { offset: -92 });
      } else {
        const y = el.getBoundingClientRect().top + window.scrollY - 92;
        window.scrollTo({ top: y, behavior: "smooth" });
      }
    }
  };

  const handleLogout = () => {
    void dispatch(logoutPengguna());
    navigate(ROUTES.auth.login, { replace: true });
  };

  const dockTitle = isDashboard
    ? "Dashboard"
    : isSystemPage
      ? "Sistem"
      : section
        ? section.prefix.split("/").filter(Boolean).pop()?.replaceAll("-", " ") ??
          "Modul"
        : "Menu";

  const navItemsToRender = (isSystemPage
    ? systemNavItems
    : section
      ? section.items
      : []
  ).filter((item) => !pengguna || canAccess(item.to, pengguna.role));

  const activeNav = navItemsToRender
    .filter((item) => pathname === item.to || pathname.startsWith(`${item.to}/`))
    .sort((a, b) => b.to.length - a.to.length)[0];

  return (
    <>
      {/* Desktop Left Floating Vertical Icon Dock (Consistent 72px width across all admin pages) */}
      <aside
        aria-label={`Sub-Fitur ${dockTitle}`}
        className="sticky top-[82px] hidden h-[calc(100vh-100px)] max-h-[calc(100vh-100px)] w-[72px] shrink-0 flex-col items-center justify-between py-1 print:hidden lg:flex z-30"
      >
        {/* Contextual Sub-Features Pill */}
        <div className="flex w-full flex-col items-center gap-1.5">
          <span className="max-w-[68px] truncate rounded-full border border-[#09A46E]/20 bg-[#E8F7F1] px-2 py-0.5 text-center text-[9px] font-extrabold uppercase tracking-wider text-[#09A46E]">
            {dockTitle}
          </span>

          {isDashboard ? (
            <div className="flex flex-col items-center gap-1.5 rounded-full border border-[#E4EDE8] bg-white px-2 py-2 shadow-[0_4px_20px_rgba(9,164,110,0.05)]">
              {dashboardSubItems.map((sub) => {
                const isActive = activeDashAnchor === sub.id;
                return (
                  <div key={sub.id} className="group relative">
                    <button
                      type="button"
                      onClick={() => handleDashboardJump(sub.id, sub.targetId)}
                      aria-label={sub.label}
                      className={`flex h-10 w-10 cursor-pointer items-center justify-center rounded-full transition-all duration-200 ${isActive
                        ? "scale-105 bg-[#09A46E] text-white shadow-md shadow-[#09A46E]/30"
                        : "text-[#6B7280] hover:bg-[#E8F7F1] hover:text-[#09A46E]"
                        }`}
                    >
                      {getSectionIcon(sub.label)}
                    </button>
                    <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-[54px] top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-[#111827] text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
                      {sub.label}
                    </div>
                  </div>
                );
              })}
            </div>
          ) : navItemsToRender.length > 0 ? (
            <div className="flex flex-col items-center gap-1.5 rounded-full border border-[#E4EDE8] bg-white px-2 py-2 shadow-[0_4px_20px_rgba(9,164,110,0.05)]">
              {navItemsToRender.map((item) => {
                const isActive = activeNav?.to === item.to;
                return (
                  <div key={item.to} className="group relative">
                    <NavLink
                      to={item.to}
                      aria-label={item.label}
                      className={`flex h-10 w-10 items-center justify-center rounded-full transition-all duration-200 ${isActive
                        ? "scale-105 bg-[#09A46E] text-white shadow-md shadow-[#09A46E]/30"
                        : "text-[#6B7280] hover:bg-[#E8F7F1] hover:text-[#09A46E]"
                        }`}
                    >
                      {getSectionIcon(item.label)}
                    </NavLink>
                    <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-[54px] top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-[#111827] text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
                      {item.label}
                    </div>
                  </div>
                );
              })}
            </div>
          ) : (
            <div className="flex flex-col items-center gap-1.5 rounded-full border border-[#E4EDE8] bg-white px-2 py-2 shadow-[0_4px_20px_rgba(9,164,110,0.05)]">
              <div className="group relative">
                <NavLink
                  to={ROUTES.admin.dashboard.root}
                  aria-label="Kembali ke Dashboard"
                  className="flex h-10 w-10 items-center justify-center rounded-full text-[#6B7280] hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-colors duration-150"
                >
                  <CheckCircle2 size={17} />
                </NavLink>
                <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-[54px] top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-[#111827] text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
                  Dashboard Utama
                </div>
              </div>
            </div>
          )}
        </div>

        {/* Bottom Controls Pill (Settings & Logout) */}
        <div className="bg-white rounded-full py-2 px-2 shadow-[0_4px_20px_rgba(9,164,110,0.05)] border border-[#E4EDE8] flex flex-col items-center gap-1.5">
          <div className="relative group">
            <button
              type="button"
              onClick={() => onOpenProfile?.()}
              className="w-10 h-10 rounded-full flex items-center justify-center text-[#6B7280] hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-all cursor-pointer"
              aria-label="Pengaturan Profil & Akun"
            >
              <Settings size={17} />
            </button>
            <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-[54px] top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-[#111827] text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
              Pengaturan Akun
            </div>
          </div>

          <div className="relative group">
            <button
              id="admin-dock-btn-logout"
              type="button"
              onClick={handleLogout}
              className="w-10 h-10 rounded-full flex items-center justify-center text-[#6B7280] hover:bg-red-50 hover:text-red-600 transition-all cursor-pointer"
              aria-label="Keluar Sesi"
            >
              <LogOut size={17} />
            </button>
            <div className="pointer-events-none opacity-0 group-hover:opacity-100 transition-opacity duration-150 absolute left-[54px] top-1/2 -translate-y-1/2 px-3 py-1.5 rounded-xl bg-red-600 text-white text-xs font-semibold whitespace-nowrap shadow-lg z-50">
              Keluar (Logout)
            </div>
          </div>
        </div>
      </aside>

      {/* Mobile Sub-menu Pill Bar */}
      {navItemsToRender.length >= 2 && (
        <nav
          aria-label="Sub-menu"
          className="sticky top-[66px] sm:top-[70px] z-30 mb-3 flex w-full min-w-0 items-center gap-1 overflow-x-auto rounded-2xl border border-[#DCE3DE] bg-white/95 backdrop-blur-md p-1.5 text-xs shadow-sm print:hidden lg:hidden [scrollbar-width:none] [&::-webkit-scrollbar]:hidden"
        >
          {navItemsToRender.map((item) => {
            const isActive = activeNav?.to === item.to;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                className={`inline-flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-xl px-3 py-2 font-semibold transition-colors ${isActive
                  ? "bg-[#09A46E] text-white shadow-sm"
                  : "text-[#526158] hover:bg-[#E8F7F1] hover:text-[#09A46E]"
                  }`}
              >
                {getSectionIcon(item.label)}
                {item.label}
              </NavLink>
            );
          })}
        </nav>
      )}
    </>
  );
}
