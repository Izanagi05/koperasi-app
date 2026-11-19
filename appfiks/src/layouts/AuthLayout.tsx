import { Suspense } from "react";
import { Outlet, useLocation } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import { LoginSkeleton, RegisterSkeleton } from "@/components/ui/Skeleton";

export default function AuthLayout() {
  const location = useLocation();
  const isLoginPage =
    location.pathname === ROUTES.auth.login ||
    location.pathname === "/login" ||
    location.pathname === "/auth/login";
  const isRegisterPage =
    location.pathname === ROUTES.auth.register ||
    location.pathname === "/register";

  const authFallback = isRegisterPage ? <RegisterSkeleton /> : <LoginSkeleton />;

  // Halaman login & register adalah full-screen dua kolom mandiri, tidak dibungkus dalam card sempit max-w-md
  if (isLoginPage || isRegisterPage) {
    return (
      <Suspense fallback={authFallback}>
        <Outlet />
      </Suspense>
    );
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-[#F7F8F5] p-4">
      <div className="w-full max-w-md rounded-2xl border border-[#DCE3DE] bg-white p-6 shadow-lg sm:p-8">
        <Suspense fallback={authFallback}>
          <Outlet />
        </Suspense>
      </div>
    </div>
  );
}
