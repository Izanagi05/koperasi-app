import { useEffect } from "react";
import { fetchMe, logoutUser} from "@/services/authService"
import { useAppDispatch, useAppSelector, useCan } from "@/hooks/useApp";
import { useRoute } from "@/lib/useRoute";
import { routes } from "@/routes";
import Login from "@/pages/Login";
import AppShell from "@/components/layout/AppShell";
import { nav } from "@/config/navigation";

export default function App() {
  const dispatch = useAppDispatch();
  const { user, token, checking } = useAppSelector((state) => state.auth);
  const can = useCan();
  const [route, go] = useRoute();
  const currentRoute = route;

  // Buka ulang aplikasi: pulihkan sesi dari token yang tersimpan.
  useEffect(() => {
    if (token && !user) {
      dispatch(fetchMe());
    }
  }, [dispatch, token, user]);

  // Token ditolak BE (401) -> keluar otomatis.
  useEffect(() => {
    const onExpired = () => {
      dispatch(logoutUser());
    };

    window.addEventListener("auth:expired", onExpired);
    return () => window.removeEventListener("auth:expired", onExpired);
  }, [dispatch]);

  if (checking && !user) {
    return <p className="grid min-h-screen place-items-center text-slate-500">Memuat sesi...</p>;
  }

  if (!user) return <Login />;

  const navItems = nav.flatMap((item): { route: string; perm?: string }[] =>
    item.children
      ? item.children.map(({ route, perm }) => ({ route, perm }))
      : item.route
        ? [{ route: item.route, perm: item.perm }]
        : [],
  );
  const perm = navItems.find((item) => item.route === currentRoute)?.perm;
  const page = routes[currentRoute];
  const allowed = !!page && (!perm || can(perm));

  return (
    <AppShell route={currentRoute} go={go} title={page?.title ?? "Tidak ditemukan"}>
      {allowed && page ? (
        <div key={currentRoute}>{page.element}</div>
      ) : (
        <p className="py-20 text-center text-slate-500">
          Halaman tidak tersedia atau Anda tidak memiliki akses.
        </p>
      )}
    </AppShell>
  );
}
