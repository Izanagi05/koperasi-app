import { Suspense, useEffect, useRef, useState } from "react";
import { Link, Outlet, useLocation, useNavigation } from "react-router-dom";
import { FileText, Globe, Settings, ShieldCheck } from "lucide-react";

import { canAccess } from "@/config/access";
import { ROUTES } from "@/config/routes";

import SectionNav from "@/components/navigation/SectionNav";
import AdminSidebar from "@/components/navigation/AdminSidebar";
import AuthNavbar from "@/components/ui/AuthNavbar";
import GlobalSearchModal from "@/components/admin/GlobalSearchModal";
import { ProfileSettingsModal } from "@/components/profile/ProfileSettingsModal";
import { IdleSessionModal } from "@/components/ui/IdleSessionModal";
import { AdminModuleSkeleton } from "@/components/ui/AdminModuleSkeleton";

import { IconLogAudit } from "@/components/ui/Icons";

import { useAppDispatch, useAppSelector } from "@/store/hooks";

import { fetchAnggota } from "@/store/slices/anggotaSlice";

import {
  fetchSimpanan,
  fetchSimpananAccounts,
  fetchSimpananRules,
} from "@/store/slices/simpananSlice";

import {
  fetchPinjaman,
  fetchPinjamanProducts,
  fetchPinjamanRules,
} from "@/store/slices/pinjamanSlice";

import {
  fetchCashBankAccounts,
  fetchKeuanganCategories,
  fetchKeuanganOverview,
  fetchKeuanganTransaksi,
} from "@/store/slices/keuanganSlice";

import {
  fetchPersediaanCategories,
  fetchPersediaanItems,
  fetchMonthlyPersediaanRecap,
  fetchPersediaanMovements,
  fetchPersediaanPurchases,
  fetchPersediaanSales,
} from "@/store/slices/persediaanSlice";

import {
  ambilDataInventaris,
  ambilDataPenyusutanInventaris,
  ambilLaporanRegisterInventaris,
} from "@/store/slices/inventarisSlice";

import {
  fetchAkuntansiAccounts,
  fetchAkuntansiPeriods,
  fetchGeneralJournals,
  fetchTrialBalance,
} from "@/store/slices/akuntansiSlice";

import {
  fetchShuDeductionRules,
  fetchShuDistributionRules,
  fetchShuCalculations,
  fetchShuPeriods,
  fetchShuSchemes,
} from "@/store/slices/shuSlice";

import {
  ambilKontenCmsAdmin,
  ambilKontenCmsPublik,
} from "@/store/slices/cmsSlice";

import { fetchLogAuditLogs } from "@/store/slices/logAuditSlice";

import {
  fetchPinjamanApprovalSteps,
  fetchSimpananTypes,
} from "@/store/slices/referensiSlice";

import { fetchManagedPengguna } from "@/store/slices/penggunaSlice";
import { fetchMe } from "@/store/slices/autentikasiSlice";

export default function AdminLayout() {
  const pengguna = useAppSelector(
    (state) => state.autentikasi.currentUser,
  );

  const dispatch = useAppDispatch();
  const location = useLocation();
  const navigation = useNavigation();
  const isRouteNavigating = navigation.state === "loading";
  const prevAdminPathRef = useRef<string>(location.pathname);
  const [isPageSwitching, setIsPageSwitching] = useState(false);

  useEffect(() => {
    const prevPath = prevAdminPathRef.current;
    if (prevPath === location.pathname) return;
    prevAdminPathRef.current = location.pathname;

    // Jangan tampilkan skeleton ulang saat berpindah sub-tab di dalam CMS (/admin/konten/*)
    const bothInCms =
      prevPath.startsWith("/admin/konten") &&
      location.pathname.startsWith("/admin/konten");
    if (bothInCms) return;

    setIsPageSwitching(true);
    const timer = window.setTimeout(() => {
      setIsPageSwitching(false);
    }, 200);
    return () => window.clearTimeout(timer);
  }, [location.pathname]);

  const showAdminSkeleton = isRouteNavigating || isPageSwitching;
  const sessionInitialized = useAppSelector(
    (state) => state.autentikasi.sessionInitialized,
  );
  const isAuthenticated = useAppSelector(
    (state) => state.autentikasi.isAuthenticated,
  );
  const authStatus = useAppSelector(
    (state) => state.autentikasi.status,
  );
  const cmsKonten = useAppSelector((state) => state.cms.kontenPublik);
  const cmsPublikSudahDimuat = useAppSelector(
    (state) => state.cms.kontenPublikSudahDimuat,
  );
  const siteTitle =
    cmsKonten?.siteTitle?.trim() || "Koperasi Peduli Buruh Migran";
  const hasRequestedMe = useRef(false);

  useEffect(() => {
    if (hasRequestedMe.current || authStatus === "loading") return;

    if (!sessionInitialized || isAuthenticated) {
      hasRequestedMe.current = true;
      void dispatch(fetchMe());
    }
  }, [
    dispatch,
    sessionInitialized,
    isAuthenticated,
    authStatus,
  ]);

  // Muat branding & logo CMS koperasi secara global untuk navbar pengurus
  useEffect(() => {
    if (!cmsPublikSudahDimuat) {
      void dispatch(ambilKontenCmsPublik());
    }
  }, [dispatch, cmsPublikSudahDimuat]);
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [isSearchOpen, setIsSearchOpen] = useState(false);
  const [isProfileModalOpen, setIsProfileModalOpen] = useState(false);

  // Shortcut universal Ctrl+K / Cmd+K untuk Global Command Search
  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        setIsSearchOpen((prev) => !prev);
      }
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, []);

  const requestedDataGroup = useRef<string | null>(null);

  // ==========================================================================
  // FETCH DATA BERDASARKAN HALAMAN AKTIF
  // ==========================================================================

  useEffect(() => {
    if (!sessionInitialized || !isAuthenticated) return;
    const path = location.pathname;
    const year = new Date().getFullYear();

    const group =
      path.includes("/keanggotaan")
        ? "members"
        : path.includes("/simpanan")
          ? "savings"
          : path.includes("/pinjaman/jenis") ||
            path.includes("/pinjaman/aturan")
            ? "loan-settings"
            : path.includes("/pinjaman")
              ? "loans"
              : path.includes("/keuangan")
                ? "finance"
                : path.includes("/persediaan/penjualan")
                  ? "stock-sales"
                  : path.includes("/persediaan/laporan")
                    ? "stock-report"
                    : path.includes("/persediaan")
                      ? "stock"
                      : path.includes("/inventaris-kantor/laporan")
                        ? "laporan-inventaris"
                        : path.includes("/inventaris-kantor")
                          ? "inventaris"
                          : path.includes("/akuntansi/neraca-saldo")
                            ? "trial-balance"
                            : path.includes("/akuntansi")
                              ? "accounting"
                              : path.includes("/laporan/phu")
                                ? "report-phu"
                                : path.includes("/laporan/neraca")
                                  ? "report-balance"
                                  : path.includes("/laporan")
                                    ? "reports"
                                    : path.includes("/shu")
                                      ? "shu"
                                      : path.includes("/konten")
                                        ? "cms"
                                        : path.includes("/audit-log")
                                          ? "audit"
                                          : path.includes("/pengguna") ||
                                            path.includes("/peran")
                                            ? "users"
                                            : path.includes("/dashboard") ||
                                              path === "/admin" ||
                                              path === "/admin/"
                                              ? "dashboard"
                                              : null;

    if (!group || requestedDataGroup.current === group) return;

    requestedDataGroup.current = group;

    if (group === "members") {
      void dispatch(fetchAnggota());
      void dispatch(fetchSimpanan());
      void dispatch(fetchPinjaman());
    }

    else if (group === "users") {
      void dispatch(fetchManagedPengguna());
    }

    else if (group === "savings") {
      void dispatch(fetchAnggota());
      void dispatch(fetchSimpanan());
      void dispatch(fetchSimpananAccounts());
      void dispatch(fetchSimpananRules());
      void dispatch(fetchSimpananTypes());
    }

    else if (group === "loan-settings") {
      void dispatch(fetchPinjamanProducts(false));
      void dispatch(fetchPinjamanRules());
      void dispatch(fetchPinjamanApprovalSteps());
    }

    else if (group === "loans") {
      void dispatch(fetchPinjaman());
      void dispatch(fetchAnggota());
      void dispatch(fetchPinjamanProducts());
      void dispatch(fetchPinjamanRules());
    }

    else if (group === "finance") {
      void dispatch(fetchKeuanganCategories());
      void dispatch(fetchKeuanganTransaksi());
      void dispatch(fetchCashBankAccounts(false));
    }

    else if (group === "stock") {
      void dispatch(fetchPersediaanCategories());
      void dispatch(fetchPersediaanItems());
      void dispatch(fetchPersediaanPurchases());
      void dispatch(fetchPersediaanSales());
      void dispatch(fetchPersediaanMovements());
    }

    else if (group === "stock-sales") {
      void dispatch(fetchAnggota());
      void dispatch(fetchPersediaanCategories());
      void dispatch(fetchPersediaanItems());
      void dispatch(fetchPersediaanPurchases());
      void dispatch(fetchPersediaanSales());
      void dispatch(fetchPersediaanMovements());
    }

    else if (group === "inventaris") {
      void dispatch(fetchAkuntansiPeriods());
      void dispatch(ambilDataInventaris());
      void dispatch(ambilDataPenyusutanInventaris());
    }

    else if (group === "laporan-inventaris") {
      void dispatch(fetchAkuntansiPeriods());
      void dispatch(ambilDataInventaris());
      void dispatch(ambilDataPenyusutanInventaris());
      void dispatch(ambilLaporanRegisterInventaris(year));
    }

    else if (group === "accounting") {
      void dispatch(fetchAkuntansiPeriods());
      void dispatch(fetchAkuntansiAccounts());
      void dispatch(fetchGeneralJournals());
    }

    else if (group === "trial-balance") {
      void dispatch(fetchAkuntansiPeriods());
      void dispatch(fetchAkuntansiAccounts());
      void dispatch(fetchGeneralJournals());
      void dispatch(fetchTrialBalance(`${year}-12-31`));
    }

    else if (group === "report-phu" || group === "report-balance") {
      // Laporan memuat data sesuai tahun yang dipilih oleh halaman.
    }

    else if (group === "reports") {
      // Halaman ringkasan laporan memuat PHU dan neraca
      // melalui endpoint report masing-masing.
    }

    else if (group === "shu") {
      void dispatch(fetchAkuntansiPeriods());
      void dispatch(fetchShuSchemes());

      void dispatch(fetchShuPeriods()).then((result) => {
        if (fetchShuPeriods.fulfilled.match(result)) {
          result.payload.forEach((period) => {
            void dispatch(fetchShuCalculations(period.id));
          });
        }
      });

      void dispatch(fetchCashBankAccounts(false));
      void dispatch(fetchKeuanganTransaksi());
      void dispatch(fetchShuDeductionRules());
      void dispatch(fetchShuDistributionRules(year));
    }

    else if (group === "stock-report") {
      void dispatch(fetchPersediaanCategories());
      void dispatch(fetchPersediaanItems());

      void dispatch(
        fetchMonthlyPersediaanRecap({
          year,
          month: new Date().getMonth() + 1,
        }),
      );
    }

    else if (group === "cms") {
      void dispatch(ambilKontenCmsAdmin());
    }

    else if (group === "audit") {
      void dispatch(fetchLogAuditLogs());
    }

    else if (group === "dashboard") {
      void Promise.allSettled([
        dispatch(fetchLogAuditLogs()),
        dispatch(fetchAnggota()),
        dispatch(fetchPinjaman()),
        dispatch(fetchSimpanan()),
        dispatch(fetchKeuanganOverview()),
        dispatch(fetchCashBankAccounts(false)),
        dispatch(fetchKeuanganCategories()),
        dispatch(fetchKeuanganTransaksi()),
        dispatch(fetchAkuntansiPeriods()),
        dispatch(fetchAkuntansiAccounts()),
        dispatch(fetchGeneralJournals()),
        dispatch(fetchPersediaanItems()),
        dispatch(fetchPersediaanPurchases()),
        dispatch(fetchPersediaanSales()),
        dispatch(fetchShuPeriods(year)),
      ]).then((results) => {
        const shuResult = results[14];
        if (
          shuResult &&
          shuResult.status === "fulfilled" &&
          fetchShuPeriods.fulfilled.match(shuResult.value)
        ) {
          shuResult.value.payload.forEach((period) => {
            void dispatch(fetchShuCalculations(period.id));
          });
        }
      });

      if (pengguna.role === "sekretaris" || pengguna.role === "ketua") {
        void dispatch(ambilKontenCmsAdmin());
      }
    }
  }, [
    dispatch,
    location.pathname,
    pengguna.role,
    sessionInitialized,
    isAuthenticated,
  ]);

  // ==========================================================================
  // RENDER
  // ==========================================================================

  return (
    <div className="min-h-screen flex flex-col w-full overflow-x-clip bg-[#F2F6F4] font-sans antialiased text-[#17211C] selection:bg-[#09A46E]/15 selection:text-[#09A46E]">

      {/* SIDEBAR */}
      <AdminSidebar
        open={sidebarOpen}
        onClose={() => setSidebarOpen(false)}
        onOpenProfile={() => setIsProfileModalOpen(true)}
      />

      {/* AUTH NAVBAR */}
      <AuthNavbar
        onOpenSidebar={() => setSidebarOpen(true)}
        onOpenSearch={() => setIsSearchOpen(true)}
        onOpenProfile={() => setIsProfileModalOpen(true)}
      />

      {/* GLOBAL COMMAND SEARCH MODAL */}
      {isSearchOpen && (
        <GlobalSearchModal
          isOpen={isSearchOpen}
          onClose={() => setIsSearchOpen(false)}
          onOpenProfile={() => setIsProfileModalOpen(true)}
        />
      )}

      {/* MODAL PENGATURAN AKUN & PROFIL */}
      <ProfileSettingsModal
        isOpen={isProfileModalOpen}
        onClose={() => setIsProfileModalOpen(false)}
      />

      {/* IDLE SESSION AUTO-LOGOUT SECURITY */}
      <IdleSessionModal />

      {/* MAIN CONTENT */}
      <div className="mx-auto flex flex-col lg:flex-row w-full max-w-[1440px] flex-1 items-start gap-4 px-4 pb-6 pt-2 sm:gap-5 sm:px-6 lg:gap-6 lg:px-8 relative">

        <SectionNav onOpenProfile={() => setIsProfileModalOpen(true)} />

        <main className="relative flex min-h-[calc(100vh-110px)] min-w-0 w-full flex-1 flex-col pt-1 sm:pt-2 print:m-0 print:max-w-none print:p-0">

          {/* PENGAWAS READ-ONLY NOTICE */}
          {pengguna?.role === "pengawas" && (
            <div className="mb-5 flex flex-col justify-between gap-3 rounded-2xl border border-[#09A46E]/25 bg-white p-4 text-xs text-[#17211C] shadow-xs sm:flex-row sm:items-center print:hidden">

              <div className="flex items-start gap-2.5 sm:items-center">
                <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-[#E8F7F1] text-[#09A46E]">
                  <IconLogAudit size={16} />
                </span>

                <span>
                  <strong className="text-[#09A46E]">
                    Mode Badan Pengawas (Read-Only Audit):
                  </strong>{" "}
                  Anda memiliki akses untuk meninjau data kas, saldo,
                  portofolio pinjaman, dan log audit. Hak eksekusi
                  mutasi kas dinonaktifkan sesuai aturan pengawasan.
                </span>
              </div>

              <span className="shrink-0 self-start rounded-full bg-[#E8F7F1] px-3 py-1 font-mono text-[10px] font-bold text-[#09A46E] sm:self-center">
                AUDIT_ACTIVE
              </span>
            </div>
          )}

          {/* TOP PAGE LOADING BAR (SLIM, HIGH-END EMERALD NPROGRESS STYLE) */}
          {showAdminSkeleton && (
            <div className="absolute top-0 left-0 right-0 h-1 overflow-hidden rounded-full bg-emerald-100/70 z-20">
              <div className="h-full w-2/5 rounded-full bg-gradient-to-r from-[#09A46E] via-[#22C55E] to-[#09A46E] animate-progress-indeterminate" />
            </div>
          )}

          {/* PAGE CONTENT */}
          <div className="w-full min-w-0 flex-1">
            {showAdminSkeleton ? (
              <AdminModuleSkeleton
                pathname={navigation.location?.pathname || location.pathname}
              />
            ) : (
              <Suspense
                fallback={
                  <AdminModuleSkeleton pathname={location.pathname} />
                }
              >
                <div
                  key={
                    location.pathname.startsWith("/admin/konten")
                      ? "/admin/konten"
                      : location.pathname
                  }
                  className="page-transition-enter"
                >
                  <Outlet />
                </div>
              </Suspense>
            )}
          </div>

          {/* FOOTER PENGURUS — BENTO CARD KONSISTEN DENGAN PALET EMERALD (#F2F6F4 / #FFFFFF / #09A46E) */}
          <footer className="mt-6 rounded-2xl border border-[#E4EDE8] bg-white px-5 py-4 shadow-[0_2px_16px_rgba(9,164,110,0.05)] print:hidden sm:px-6">
            <div className="flex flex-col gap-3.5 md:flex-row md:items-center md:justify-between">
              {/* Kiri: Identitas Koperasi & Status Regulasi */}
              <div className="flex items-center gap-3">
                <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl border border-[#09A46E]/15 bg-[#E8F7F1] text-[#09A46E]">
                  <ShieldCheck size={17} />
                </span>
                <div className="min-w-0">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="truncate text-xs font-extrabold tracking-tight text-[#17211C]">
                      {siteTitle}
                    </span>
                    <span className="inline-flex items-center gap-1 rounded-full border border-[#09A46E]/15 bg-[#E8F7F1] px-2 py-0.5 font-mono text-[10px] font-bold text-[#09A46E]">
                      <span className="h-1.5 w-1.5 rounded-full bg-[#09A46E]" />
                      UU No. 25/1992
                    </span>
                  </div>
                  <p className="mt-0.5 text-[11px] text-[#526158]">
                    Panel Eksekutif &amp; Operasional Pengurus — Tata Kelola Keuangan Transparan.
                  </p>
                </div>
              </div>

              {/* Kanan: Navigasi Cepat & Hak Cipta */}
              <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[#F2F6F4] pt-3 md:justify-end md:border-t-0 md:pt-0">
                <div className="flex flex-wrap items-center gap-1 text-[11px] font-semibold text-[#526158]">
                  {canAccess(ROUTES.admin.auditLog, pengguna.role) && (
                    <Link
                      to={ROUTES.admin.auditLog}
                      className="inline-flex items-center gap-1.5 rounded-full px-3 py-1 hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-colors"
                    >
                      <FileText size={12} />
                      <span>Audit Log</span>
                    </Link>
                  )}
                  {canAccess(ROUTES.admin.pengaturan, pengguna.role) && (
                    <Link
                      to={ROUTES.admin.pengaturan}
                      className="inline-flex items-center gap-1.5 rounded-full px-3 py-1 hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-colors"
                    >
                      <Settings size={12} />
                      <span>Pengaturan</span>
                    </Link>
                  )}
                  <Link
                    to={ROUTES.home}
                    className="inline-flex items-center gap-1.5 rounded-full px-3 py-1 hover:bg-[#E8F7F1] hover:text-[#09A46E] transition-colors"
                  >
                    <Globe size={12} />
                    <span>Portal Publik</span>
                  </Link>
                </div>

                <span className="hidden h-3.5 w-px bg-[#DCE3DE] sm:inline-block" />

                <p className="text-[11px] font-medium text-[#7A857F]">
                  © {new Date().getFullYear()} {siteTitle}
                </p>
              </div>
            </div>
          </footer>
        </main>
      </div>
    </div>
  );
}