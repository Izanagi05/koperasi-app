import { Suspense, useEffect, useRef, useState } from "react";
import { Outlet, useLocation, useNavigation } from "react-router-dom";
import { PageRouteSkeleton } from "@/components/ui/PageRouteSkeleton";
import { isLandingPath } from "@/config/routes";

function getRouteArea(
  pathname: string,
): "admin" | "member" | "auth" | "landing" | "public" {
  const p = (pathname || "/").toLowerCase();
  if (p.startsWith("/admin")) return "admin";
  if (p.startsWith("/anggota") || p.startsWith("/calon")) return "member";
  if (
    p.startsWith("/login") ||
    p.startsWith("/register") ||
    p.startsWith("/auth/") ||
    p.startsWith("/lupa-password") ||
    p.startsWith("/reset-password")
  ) {
    return "auth";
  }
  if (isLandingPath(p)) return "landing";
  return "public";
}

export default function RootLayout() {
  const location = useLocation();
  const navigation = useNavigation();

  const currentArea = getRouteArea(location.pathname);
  const targetPath = navigation.location?.pathname || location.pathname;
  const targetArea = getRouteArea(targetPath);

  const isLoading = navigation.state === "loading";
  const isCrossAreaNavigating =
    isLoading &&
    (targetArea !== currentArea ||
      (currentArea === "auth" && targetPath !== location.pathname));

  const prevLocationKeyRef = useRef<string>(location.pathname);
  const [transitionPath, setTransitionPath] = useState<string | null>(null);

  useEffect(() => {
    const prevPath = prevLocationKeyRef.current;
    if (prevPath === location.pathname) return;

    const prevArea = getRouteArea(prevPath);
    const nextArea = getRouteArea(location.pathname);
    prevLocationKeyRef.current = location.pathname;

    // Tetap pada LandingPage yang sama saat berpindah antar clean slug section
    // (misalnya / <-> /tentang-koperasi) agar tidak reset scroll atau re-mount halaman.
    if (prevArea === "landing" && nextArea === "landing") return;

    // Scroll ke atas hanya bila halaman sedang tidak berada di posisi atas
    // agar elemen sticky (navbar & sidebar dock) tidak ikut bergeser saat pindah menu.
    if (!location.hash && window.scrollY > 0) {
      const lenis = (window as unknown as {
        lenis?: { scrollTo: (target: number, opts?: { immediate?: boolean }) => void };
      }).lenis;
      if (lenis?.scrollTo) {
        lenis.scrollTo(0, { immediate: true });
      } else {
        window.scrollTo({ top: 0, behavior: "instant" as ScrollBehavior });
      }
    }

    // Tampilkan micro-skeleton halus saat berpindah antar area utama
    // (mis. Landing -> Login, Login -> Register, Landing -> Portal, dsb.)
    const shouldShowFullSkeleton =
      prevArea !== nextArea ||
      (nextArea === "auth" && prevPath !== location.pathname);

    if (shouldShowFullSkeleton) {
      setTransitionPath(location.pathname);
      const timer = window.setTimeout(() => {
        setTransitionPath(null);
      }, 240);
      return () => window.clearTimeout(timer);
    }
  }, [location.pathname, location.hash]);

  const showTopProgressBar = isLoading || Boolean(transitionPath);
  const fullPageSkeletonPath = isCrossAreaNavigating
    ? targetPath
    : transitionPath;

  return (
    <>
      {/* Global Top Emerald Progress Bar */}
      {showTopProgressBar && (
        <div
          className="fixed top-0 left-0 right-0 z-[9999] h-[3px] overflow-hidden bg-emerald-100/70 pointer-events-none"
          aria-hidden="true"
        >
          <div className="h-full w-2/5 rounded-full bg-gradient-to-r from-[#09A46E] via-[#22C55E] to-[#09A46E] animate-progress-indeterminate shadow-[0_0_10px_rgba(9,164,110,0.6)]" />
        </div>
      )}

      {fullPageSkeletonPath ? (
        <PageRouteSkeleton pathname={fullPageSkeletonPath} />
      ) : (
        <Suspense fallback={<PageRouteSkeleton pathname={location.pathname} />}>
          <div
            key={currentArea === "public" || currentArea === "auth" ? location.pathname : currentArea}
            className={
              currentArea === "public" || currentArea === "auth" || currentArea === "landing"
                ? "page-transition-enter min-h-screen"
                : "min-h-screen"
            }
          >
            <Outlet />
          </div>
        </Suspense>
      )}
    </>
  );
}
