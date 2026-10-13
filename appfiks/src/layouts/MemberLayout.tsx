import { Outlet } from "react-router-dom";
import MemberNavbar from "@/components/navigation/MemberNavbar";
import type { MemberStatus } from "@/types/auth";

export default function MemberLayout({ status }: { status: MemberStatus }) {
  return (
    <div className="min-h-screen bg-gray-50">
      <MemberNavbar status={status} />
      <main className="mx-auto max-w-5xl p-6">
        <Outlet />
      </main>
    </div>
  );
}
