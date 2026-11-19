import React from "react";
import {
  LoginSkeleton,
  MemberDashboardSkeleton,
  MemberLoanSkeleton,
  MemberSavingsSkeleton,
  MemberTransactionsSkeleton,
  PublicLandingSkeleton,
  RegisterSkeleton,
} from "./Skeleton";
import { AdminModuleSkeleton } from "./AdminModuleSkeleton";

interface RouteSkeletonProps {
  pathname?: string;
}

/**
 * Skeleton khusus isi konten Portal Anggota / Calon Anggota (di dalam MemberLayout)
 */
export const MemberModuleSkeleton: React.FC<RouteSkeletonProps> = ({
  pathname = "",
}) => {
  const p = (pathname || "").toLowerCase();

  if (p.includes("/simpanan")) {
    return <MemberSavingsSkeleton />;
  }
  if (p.includes("/pinjaman")) {
    return <MemberLoanSkeleton />;
  }
  if (p.includes("/riwayat-transaksi") || p.includes("/transaksi")) {
    return <MemberTransactionsSkeleton />;
  }

  return <MemberDashboardSkeleton />;
};

/**
 * Skeleton full-page untuk transisi lintas area (Landing <-> Login <-> Register <-> Portal)
 * dan initial hydration/session loading.
 */
export const PageRouteSkeleton: React.FC<RouteSkeletonProps> = ({
  pathname = "",
}) => {
  const p = (pathname || "/").toLowerCase();

  if (p.startsWith("/register")) {
    return <RegisterSkeleton />;
  }

  if (
    p.startsWith("/login") ||
    p.startsWith("/auth/") ||
    p.startsWith("/lupa-password") ||
    p.startsWith("/reset-password")
  ) {
    return <LoginSkeleton />;
  }

  if (p.startsWith("/admin")) {
    return (
      <div className="min-h-screen bg-[#F2F6F4] p-4 sm:p-6 lg:p-8">
        <div className="mx-auto max-w-[1440px]">
          <AdminModuleSkeleton pathname={p} />
        </div>
      </div>
    );
  }

  if (p.startsWith("/anggota") || p.startsWith("/calon")) {
    return (
      <div className="min-h-screen bg-[#F7F8F5] px-4 pt-24 pb-12 sm:px-6 sm:pt-28 lg:px-8">
        <div className="mx-auto max-w-7xl">
          <MemberModuleSkeleton pathname={p} />
        </div>
      </div>
    );
  }

  return <PublicLandingSkeleton />;
};

export default PageRouteSkeleton;
