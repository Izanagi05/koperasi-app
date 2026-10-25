
import { useState, type FormEvent } from "react";
import { useNavigate } from "react-router-dom";
import { INITIAL_USERS } from "@/data/mockData";
import { useAuth } from "@/context/AuthContext";
import { HOME_BY_ROLE } from "@/config/access";
import { authApi } from "@/services/api/authApi";
import {
  Eye,
  EyeOff,
  ShieldCheck,
  ArrowRight,
  ArrowLeft,
} from "lucide-react";

import { ROUTES } from "@/config/routes";
import type { Role } from "@/types/auth";
import {
  TestimonialCard,
  GlassInputWrapper,
  type Testimonial,
} from "@/components/ui/sign-in";

type DemoAccount = {
  role: Role;
  name: string;
  title: string;
  category: "member" | "admin";
};

const DEMO_ACCOUNTS: DemoAccount[] = [
  { role: "anggota", name: INITIAL_USERS.anggota.name, title: "Anggota Aktif", category: "member" },
  { role: "calon_anggota", name: INITIAL_USERS.calon_anggota.name, title: "Calon Anggota", category: "member" },
  { role: "bendahara", name: INITIAL_USERS.bendahara.name, title: "Bendahara", category: "admin" },
  { role: "sekretaris", name: INITIAL_USERS.sekretaris.name, title: "Sekretaris", category: "admin" },
  { role: "ketua", name: INITIAL_USERS.ketua.name, title: "Ketua Koperasi", category: "admin" },
  { role: "pengawas", name: INITIAL_USERS.pengawas.name, title: "Badan Pengawas", category: "admin" },
];

const LOGIN_TESTIMONIALS: Testimonial[] = [
  {
    avatarSrc:
      "https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=120&h=120&fit=crop&crop=face",
    name: "Ibu Siti Rahmawati",
    handle: "Anggota Sejak 2021",
    text: "Sistem keuangan sangat transparan. Pinjaman usaha warung saya bebas dari praktik rente dan denda harian.",
  },
  {
    avatarSrc:
      "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=120&h=120&fit=crop&crop=face",
    name: "Budi Santoso",
    handle: "Anggota Aktif #001",
    text: "Buku kas dan pembagian SHU dapat dipantau langsung dari dashboard anggota secara berkala.",
  },
];

function matchDemoUser(identifier: string) {
  const normalized = identifier.trim().toLowerCase();
  const aliases: Record<Role, string[]> = {
    anggota: ["anggota", "budi", "budi_santoso", INITIAL_USERS.anggota.email.toLowerCase()],
    calon_anggota: ["calon", "calon_anggota", "dimas", INITIAL_USERS.calon_anggota.email.toLowerCase()],
    bendahara: ["bendahara", "nurul", INITIAL_USERS.bendahara.email.toLowerCase()],
    sekretaris: ["sekretaris", "fauzi", INITIAL_USERS.sekretaris.email.toLowerCase()],
    ketua: ["ketua", "bambang", INITIAL_USERS.ketua.email.toLowerCase()],
    pengawas: ["pengawas", "suyanto", INITIAL_USERS.pengawas.email.toLowerCase()],
  };
  return (Object.entries(aliases) as [Role, string[]][]).find(([, candidates]) => candidates.includes(normalized))?.[0] ?? null;
}

export default function LoginPage() {
  const navigate = useNavigate();
  const { setUser } = useAuth();

  const [showPassword, setShowPassword] = useState(false);
  const [form, setForm] = useState({
    identifier: "budi_santoso",
    password: "password123",
  });
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);
  const [selectedRole, setSelectedRole] = useState<Role | null>(null);

  const handleQuickLogin = (role: Role) => {
    if (loading) return;
    setSelectedRole(role);
    setError("");
    setLoading(true);
    setUser(INITIAL_USERS[role]);
    navigate(HOME_BY_ROLE[role], { replace: true });
  };

  const handleSubmit = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    setError("");

    const identifier = form.identifier.trim();
    if (!identifier || !form.password) {
      setError("Mohon lengkapi username/email dan password Anda.");
      return;
    }
    if (loading) return;

    setLoading(true);
    try {
      // Bila base URL backend diatur, gunakan sesi/API backend sebagai sumber role.
      if (import.meta.env.VITE_API_BASE_URL) {
        const session = await authApi.login({ usernameOrEmail: identifier, password: form.password });
        setUser(session.user, session.accessToken);
        navigate(HOME_BY_ROLE[session.user.role], { replace: true });
        return;
      }

      // Demo lokal hanya menerima akun yang dikenal dan password demo; role tidak ditebak dari substring bebas.
      const role = matchDemoUser(identifier);
      if (!role || form.password !== "password123") {
        setError("Akun atau password tidak sesuai. Gunakan email/username akun demo dan password password123.");
        return;
      }
      setUser(INITIAL_USERS[role]);
      navigate(HOME_BY_ROLE[role], { replace: true });
    } catch (err) {
      const message = err instanceof Error ? err.message : "Login gagal. Periksa kredensial Anda.";
      setError(message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="h-[100dvh] flex flex-col md:flex-row font-sans w-[100dvw] overflow-y-auto bg-[#F7F8F5] text-[#17211C]">
      {/* Left column: sign-in form */}
      <section className="flex-1 flex items-center justify-center p-6 sm:p-10 lg:p-12 overflow-y-auto">
        <div className="w-full max-w-md py-4">
          {/* Back button */}
          <div className="animate-element animate-delay-100 flex items-center justify-between mb-6">
            <button
              type="button"
              onClick={() => navigate(ROUTES.home)}
              className="inline-flex items-center gap-2 text-xs font-semibold text-[#526158] hover:text-[#0B6B4F] transition-colors cursor-pointer group"
            >
              <div className="w-7 h-7 rounded-xl border border-[#DCE3DE] bg-white flex items-center justify-center group-hover:border-[#0B6B4F] group-hover:bg-emerald-50/50 transition-colors shadow-2xs">
                <ArrowLeft className="w-3.5 h-3.5 transition-transform group-hover:-translate-x-0.5 text-[#526158] group-hover:text-[#0B6B4F]" />
              </div>
              <span>Kembali ke Beranda</span>
            </button>

            <span className="text-[11px] font-semibold text-[#7A857F] uppercase tracking-wider font-mono">
              Portal Resmi
            </span>
          </div>

          <div className="flex flex-col gap-5">
            {/* Title */}
            <div>
              <div className="animate-element animate-delay-100 inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-emerald-50 border border-emerald-200 text-emerald-800 text-[11px] font-semibold mb-2.5">
                <ShieldCheck className="w-3.5 h-3.5 text-emerald-700" />
                <span>Koperasi Berkah Bersama</span>
              </div>

              <h1 className="animate-element animate-delay-200 text-3xl sm:text-4xl font-extrabold leading-tight text-[#17211C] tracking-tight">
                Masuk ke Portal
              </h1>

              <p className="animate-element animate-delay-200 text-xs sm:text-sm text-[#526158] mt-1.5 leading-relaxed">
                Akses terpadu untuk anggota dan pengurus koperasi simpan pinjam gotong royong.
                <span className="block mt-1 text-[11px] text-[#7A857F]">Akun demo lokal: gunakan password <strong>password123</strong> atau pilih salah satu akun demo.</span>
              </p>
            </div>

            {/* Quick Demo Logins */}
            <div className="animate-element animate-delay-300 p-3.5 rounded-2xl bg-white border border-[#DCE3DE] shadow-xs space-y-2">
              <div className="flex items-center justify-between pb-2 border-b border-[#F0F3EF]">
                <span className="text-[11px] font-bold text-[#17211C]">
                  Pilih Akun Demo:
                </span>

                <span className="text-[10px] font-mono text-[#0B6B4F] bg-emerald-50 px-2 py-0.5 rounded-full font-semibold border border-emerald-200">
                  1-Klik Masuk
                </span>
              </div>

              <div className="grid grid-cols-2 gap-1.5">
                {DEMO_ACCOUNTS.map((acc) => (
                  <button
                    key={acc.role}
                    type="button"
                    disabled={loading}
                    onClick={() => handleQuickLogin(acc.role)}
                    className={`p-2 rounded-xl text-left border transition-all duration-200 cursor-pointer text-xs flex flex-col justify-between ${
                      selectedRole === acc.role && loading
                        ? "bg-emerald-50 border-[#0B6B4F] ring-2 ring-[#0B6B4F]/20"
                        : "bg-[#F7F8F5]/80 hover:bg-white border-[#DCE3DE] hover:border-[#0B6B4F]"
                    }`}
                  >
                    <span className="font-bold text-[11px] text-[#17211C] truncate">
                      {acc.title}
                    </span>

                    <span className="text-[10px] text-[#526158] truncate">
                      {acc.name}
                    </span>
                  </button>
                ))}
              </div>
            </div>

            <div className="animate-element animate-delay-400 relative flex items-center justify-center my-1">
              <span className="w-full border-t border-[#DCE3DE]" />
              <span className="px-3 text-xs text-[#7A857F] bg-[#F7F8F5] absolute font-medium">
                atau dengan kredensial
              </span>
            </div>

            {/* Form */}
            <form className="space-y-4" onSubmit={handleSubmit}>
              {error && (
                <div className="p-3 rounded-xl bg-red-50 border border-red-200 text-red-800 text-xs font-medium">
                  {error}
                </div>
              )}

              <div className="animate-element animate-delay-400">
                <label className="text-xs font-bold text-[#17211C] block mb-1.5">
                  Username atau Email
                </label>

                <GlassInputWrapper>
                  <input
                    name="identifier"
                    type="text"
                    value={form.identifier}
                    onChange={(e) =>
                      setForm({ ...form, identifier: e.target.value })
                    }
                    placeholder="contoh: budi_santoso"
                    className="w-full bg-white text-xs sm:text-sm p-3.5 rounded-2xl focus:outline-none text-[#17211C] placeholder:text-[#7A857F]"
                  />
                </GlassInputWrapper>
              </div>

              <div className="animate-element animate-delay-500">
                <div className="flex items-center justify-between mb-1.5">
                  <label className="text-xs font-bold text-[#17211C]">
                    Password
                  </label>

                  <button
                    type="button"
                    onClick={() => navigate(ROUTES.auth.lupaPassword)}
                    className="text-[11px] font-semibold text-[#0B6B4F] hover:underline cursor-pointer"
                  >
                    Lupa password?
                  </button>
                </div>

                <GlassInputWrapper>
                  <div className="relative">
                    <input
                      name="password"
                      type={showPassword ? "text" : "password"}
                      value={form.password}
                      onChange={(e) =>
                        setForm({ ...form, password: e.target.value })
                      }
                      placeholder="Masukkan password Anda"
                      className="w-full bg-white text-xs sm:text-sm p-3.5 pr-11 rounded-2xl focus:outline-none text-[#17211C] placeholder:text-[#7A857F]"
                    />

                    <button
                      type="button"
                      onClick={() => setShowPassword(!showPassword)}
                      className="absolute inset-y-0 right-3 flex items-center cursor-pointer text-[#7A857F] hover:text-[#17211C] p-1"
                      aria-label={
                        showPassword
                          ? "Sembunyikan password"
                          : "Tampilkan password"
                      }
                    >
                      {showPassword ? (
                        <EyeOff className="w-4 h-4" />
                      ) : (
                        <Eye className="w-4 h-4" />
                      )}
                    </button>
                  </div>
                </GlassInputWrapper>
              </div>

              <button
                type="submit"
                disabled={loading}
                className="animate-element animate-delay-600 w-full rounded-2xl bg-[#0B6B4F] hover:bg-[#064E3B] py-3.5 font-bold text-xs sm:text-sm text-white transition-all cursor-pointer shadow-md shadow-[#0B6B4F]/20 active:scale-[0.99] flex items-center justify-center gap-2 disabled:opacity-70 mt-1"
              >
                {loading ? (
                  <span>Memproses Masuk...</span>
                ) : (
                  <>
                    <span>Masuk ke Akun Portal</span>
                    <ArrowRight className="w-4 h-4" />
                  </>
                )}
              </button>
            </form>

            <p className="animate-element animate-delay-700 text-center text-xs text-[#526158]">
              Belum terdaftar sebagai anggota?{" "}
              <button
                type="button"
                onClick={() => navigate(ROUTES.auth.register)}
                className="text-[#0B6B4F] font-bold hover:underline cursor-pointer"
              >
                Daftar Calon Anggota Baru &rarr;
              </button>
            </p>
          </div>
        </div>
      </section>

      {/* Right column: hero image + testimonials */}
      <section className="hidden lg:block flex-1 relative p-4 xl:p-6">
        <div
          className="animate-slide-right animate-delay-300 absolute inset-4 xl:inset-6 rounded-3xl bg-cover bg-center overflow-hidden shadow-2xl border border-stone-800"
          style={{
            backgroundImage:
              "url('https://images.unsplash.com/photo-1600880292089-90a7e086ee0c?w=1200&h=900&fit=crop&auto=format')",
          }}
        >
          {/* Gradient overlay */}
          <div className="absolute inset-0 bg-gradient-to-t from-[#091510] via-[#091510]/60 to-black/40" />

          {/* Top badge */}
          <div className="absolute top-8 left-8 right-8 flex items-center justify-between text-white/90">
            <div className="flex items-center gap-2.5 px-3.5 py-1.5 rounded-full bg-white/10 backdrop-blur-md border border-white/15 text-xs font-semibold">
              <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse" />
              <span>Sistem Koperasi Berbadan Hukum RI</span>
            </div>

            <span className="font-mono text-xs text-white/70 bg-black/40 px-3 py-1 rounded-full backdrop-blur-md">
              UU No. 25/1992
            </span>
          </div>

          {/* Testimonials */}
          <div className="absolute bottom-8 left-1/2 -translate-x-1/2 flex gap-4 px-8 w-full justify-center">
            <TestimonialCard
              testimonial={LOGIN_TESTIMONIALS[0]}
              delay="animate-delay-1000"
            />

            <div className="hidden xl:flex">
              <TestimonialCard
                testimonial={LOGIN_TESTIMONIALS[1]}
                delay="animate-delay-1200"
              />
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
