import { createBrowserRouter } from "react-router-dom";
import { LANDING_SECTION_ROUTES } from "@/config/routes";
import { PageRouteSkeleton } from "@/components/ui/PageRouteSkeleton";
import RootLayout from "@/layouts/RootLayout";
import AuthLayout from "@/layouts/AuthLayout";
import AnggotaLayout from "@/layouts/MemberLayout";
import AdminLayout from "@/layouts/AdminLayout";
import { page } from "./page";
import { authRoutes } from "./modules/auth.routes";
import { calonAnggotaRoutes } from "./modules/calonAnggota.routes";
import { anggotaRoutes } from "./modules/anggota.routes";
import { adminRoutes } from "./modules/admin.routes";
import {
  GuestOnly,
  RequireAdmin,
  RequireAnggota,
  RequireCalon,
  guestOnlyLoader,
  requireRoleLoader,
} from "./guards";

export const router = createBrowserRouter([
  {
    element: <RootLayout />,
    HydrateFallback: () => (
      <PageRouteSkeleton
        pathname={
          typeof window !== "undefined" ? window.location.pathname : "/"
        }
      />
    ),
    children: [
      ...LANDING_SECTION_ROUTES.map((section) => ({
        path: section.slug,
        ...page(() => import("@/pages/landing-page")),
      })),

      {
        loader: guestOnlyLoader,
        element: <GuestOnly />,
        children: [
          {
            element: <AuthLayout />,
            children: authRoutes,
          },
        ],
      },

      {
        loader: requireRoleLoader(["calon_anggota"]),
        element: <RequireCalon />,
        children: [
          {
            element: <AnggotaLayout status="calon" />,
            children: calonAnggotaRoutes,
          },
        ],
      },

      {
        loader: requireRoleLoader(
          ["anggota", "admin", "ketua", "sekretaris", "bendahara", "pengawas"],
          false,
          true,
        ),
        element: <RequireAnggota />,
        children: [
          {
            element: <AnggotaLayout status="anggota" />,
            children: anggotaRoutes,
          },
        ],
      },

      {
        loader: requireRoleLoader(["admin", "ketua", "sekretaris", "bendahara", "pengawas"], true),
        element: <RequireAdmin />,
        children: [
          {
            element: <AdminLayout />,
            children: adminRoutes,
          },
        ],
      },

      {
        path: "*",
        ...page(() => import("@/pages/NotFoundPage")),
      },
    ],
  },
]);