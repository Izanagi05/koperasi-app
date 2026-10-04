import { useState, type FormEvent } from "react";
import { Landmark, LockKeyhole, ShieldCheck } from "lucide-react";
import { loginUser } from "@/services/authService";
import { useAppDispatch, useAppSelector } from "@/hooks/useApp";
import Button from "@/components/ui/Button";

const input =
  "w-full rounded-lg border border-slate-300 px-3 py-2 text-sm outline-none focus:border-brand-500 focus:ring-2 focus:ring-brand-500/20";

export default function Login() {
  const dispatch = useAppDispatch();
  const { loading, error } = useAppSelector((s) => s.auth);
  const [id, setId] = useState("rina.wijaya");
  const [pw, setPw] = useState("admin123");

  const submit = (e: FormEvent) => {
    e.preventDefault();
    dispatch(loginUser({ identitas: id, sandi: pw })); // pesan error tampil dari state auth.error
  };

  return (
    <div className="grid min-h-screen lg:grid-cols-2">
      <div className="hidden flex-col justify-between bg-brand-900 p-12 text-white lg:flex">
        <div className="flex items-center gap-3">
          <span className="grid size-10 place-items-center rounded-xl bg-white/10"><Landmark /></span>
          <div className="text-sm leading-tight">Koperasi<br /><b className="text-base">Sejahtera Bersama</b></div>
        </div>
        <div>
          <p className="mb-3 text-xs tracking-widest text-brand-100">SISTEM INFORMASI KOPERASI</p>
          <h1 className="max-w-md text-4xl font-semibold leading-tight">Kelola koperasi lebih mudah, transparan, dan tepercaya.</h1>
          <p className="mt-4 max-w-md text-brand-100">Anggota, simpanan, pinjaman, hingga laporan keuangan dalam satu ruang kerja.</p>
        </div>
        <div className="flex items-center gap-3 text-sm"><ShieldCheck /><span>Setiap aktivitas tercatat dalam log audit.</span></div>
      </div>
      <div className="grid place-items-center p-6">
        <form className="w-full max-w-sm space-y-4" onSubmit={submit}>
          <span className="grid size-12 place-items-center rounded-xl bg-brand-50 text-brand-600"><LockKeyhole /></span>
          <div>
            <h2 className="text-2xl font-semibold text-slate-900">Selamat datang kembali</h2>
            <p className="text-sm text-slate-500">Masuk untuk melanjutkan ke ruang kerja koperasi.</p>
          </div>
          <label className="block"><span className="mb-1 block text-sm font-medium">Nama pengguna atau email</span><input className={input} value={id} onChange={(e) => setId(e.target.value)} required /></label>
          <label className="block"><span className="mb-1 block text-sm font-medium">Kata sandi</span><input className={input} type="password" value={pw} onChange={(e) => setPw(e.target.value)} required /></label>
          {error && <p className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700">{error}</p>}
          <Button type="submit" className="w-full" disabled={loading}>{loading ? "Memproses..." : "Masuk"}</Button>
          <p className="text-center text-xs text-slate-400">Demo: rina.wijaya / agus.setiawan / dian.nuraini — sandi admin123</p>
        </form>
      </div>
    </div>
  );
}
