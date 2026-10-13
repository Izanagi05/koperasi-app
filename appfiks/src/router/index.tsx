import { createBrowserRouter, Navigate } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import AuthLayout from "@/layouts/AuthLayout";
import MemberLayout from "@/layouts/MemberLayout";
import AdminLayout from "@/layouts/AdminLayout";
import { page } from "./page";
import { authRoutes } from "./modules/auth.routes";
import { calonAnggotaRoutes } from "./modules/calonAnggota.routes";
import { anggotaRoutes } from "./modules/anggota.routes";
import { adminRoutes } from "./modules/admin.routes";

export const router = createBrowserRouter([
  // TODO: ganti dengan landing page yang sudah kamu buat.
  // { path: ROUTES.home, element: <Navigate to={ROUTES.auth.login} replace /> },
  { path: ROUTES.home, ...page(() => import("@/pages/landing-page")) },
  // Tiap grup memakai layout sendiri (layout route tanpa path).
  { element: <AuthLayout />, children: authRoutes },
  { element: <MemberLayout status="calon" />, children: calonAnggotaRoutes },
  { element: <MemberLayout status="anggota" />, children: anggotaRoutes },
  { element: <AdminLayout />, children: adminRoutes },

  { path: "*", ...page(() => import("@/pages/NotFoundPage")) },
]);
