import { Outlet, useLocation } from "react-router-dom";
import { ROUTES } from "@/config/routes";

export default function AuthLayout() {
  const location = useLocation();
  const isLoginPage =
    location.pathname === ROUTES.auth.login ||
    location.pathname === "/login" ||
    location.pathname === "/auth/login";

  // Halaman login adalah full-screen dua kolom mandiri, tidak dibungkus dalam card sempit max-w-md
  if (isLoginPage) {
    return <Outlet />;
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-[#F7F8F5] p-4">
      <div className="w-full max-w-md rounded-2xl border border-[#DCE3DE] bg-white p-6 shadow-lg sm:p-8">
        <Outlet />
      </div>
    </div>
  );
}
