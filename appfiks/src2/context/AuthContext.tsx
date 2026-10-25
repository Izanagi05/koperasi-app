import { createContext, useContext, useMemo, useState, type ReactNode } from "react";
import type { SessionUser } from "@/types/auth";
import { DEV_USER } from "@/config/app";

type AuthState = {
  user: SessionUser | null;
  setUser: (user: SessionUser | null) => void;
};

const AuthContext = createContext<AuthState | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  // TODO: ganti dengan data sesi asli dari backend.
  const [user, setUser] = useState<SessionUser | null>(DEV_USER);
  const value = useMemo(() => ({ user, setUser }), [user]);
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthState {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth harus dipakai di dalam <AuthProvider>");
  return ctx;
}
