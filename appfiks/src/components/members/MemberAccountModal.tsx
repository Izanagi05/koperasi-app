import { useEffect, useState } from "react";
import { KeyRound, ShieldAlert, UserCheck } from "lucide-react";
import { useAppDispatch } from "@/store/hooks";
import { fetchAnggota, updateAnggota } from "@/store/slices/anggotaSlice";
import {
  createManagedPengguna,
  fetchManagedPengguna,
  setManagedPenggunaActive,
  updateManagedPengguna,
} from "@/store/slices/penggunaSlice";
import { Modal } from "@/components/ui/Modal";
import { Button } from "@/components/ui/Button";
import { Badge } from "@/components/ui/Badge";
import { Field, SelectInput, TextInput } from "@/components/common/Field";
import type { Anggota } from "@/types";

const ROLE_OPTIONS = [
  { value: "anggota", label: "Anggota Aktif" },
  { value: "calon_anggota", label: "Calon Anggota" },
  { value: "sekretaris", label: "Sekretaris" },
  { value: "bendahara", label: "Bendahara" },
  { value: "pengawas", label: "Pengawas" },
  { value: "ketua", label: "Ketua Koperasi" },
  { value: "admin", label: "Admin Sistem" },
];

export default function MemberAccountModal({
  isOpen,
  anggota,
  onClose,
  onSuccess,
  onError,
}: {
  isOpen: boolean;
  anggota: Anggota | null;
  onClose: () => void;
  onSuccess?: (msg: string) => void;
  onError?: (err: string) => void;
}) {
  const dispatch = useAppDispatch();

  const raw = (anggota ?? {}) as any;
  const linkedUser = raw.pengguna || raw.user;
  const linkedUserId = linkedUser?.id ?? raw.id_pengguna ?? raw.userId;

  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [role, setRole] = useState("anggota");
  const [status, setStatus] = useState<"aktif" | "non-aktif">("aktif");
  const [submitting, setSubmitting] = useState(false);
  const [localError, setLocalError] = useState("");

  useEffect(() => {
    if (!anggota) return;
    const r = anggota as any;
    const u = r.pengguna || r.user;
    setName(u?.name || anggota.nama_lengkap || anggota.fullName || "");
    setEmail(u?.email || anggota.email || "");
    setPassword("");
    setRole(
      u?.peran?.nama ||
        u?.role ||
        (String(anggota.status_keanggotaan || anggota.status).toLowerCase() === "aktif"
          ? "anggota"
          : "calon_anggota"),
    );
    setStatus(
      String(u?.status || "aktif").toLowerCase() === "non-aktif"
        ? "non-aktif"
        : "aktif",
    );
    setLocalError("");
  }, [anggota]);

  if (!anggota) return null;

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setLocalError("");

    if (!name.trim() || !email.trim()) {
      setLocalError("Nama akun dan alamat email wajib diisi.");
      return;
    }

    if (!linkedUserId && !password.trim()) {
      setLocalError("Password awal wajib diisi untuk membuat akun login baru.");
      return;
    }

    if (password.trim() && password.trim().length < 6) {
      setLocalError("Password minimal harus terdiri dari 6 karakter.");
      return;
    }

    try {
      setSubmitting(true);

      if (linkedUserId) {
        await dispatch(
          updateManagedPengguna({
            id: String(linkedUserId),
            data: {
              name: name.trim(),
              email: email.trim(),
              role,
              status,
              isActive: status === "aktif",
              ...(password.trim() ? { password: password.trim() } : {}),
            },
          }),
        ).unwrap();
      } else {
        const createdUser = await dispatch(
          createManagedPengguna({
            name: name.trim(),
            email: email.trim(),
            password: password.trim(),
            role,
            status,
          }),
        ).unwrap();

        if (createdUser?.id) {
          await dispatch(
            updateAnggota({
              memberId: String(anggota.id_anggota ?? anggota.id),
              data: {
                id_pengguna: Number(createdUser.id),
                email: email.trim(),
              } as any,
            }),
          ).unwrap();
        }
      }

      await Promise.all([
        dispatch(fetchAnggota({ force: true })),
        dispatch(fetchManagedPengguna()),
      ]);

      onSuccess?.(
        password.trim()
          ? `Akun & password baru untuk ${anggota.nama_lengkap || anggota.fullName} berhasil disimpan.`
          : `Pengaturan akun login ${anggota.nama_lengkap || anggota.fullName} berhasil diperbarui.`,
      );
      onClose();
    } catch (err: any) {
      const msg =
        typeof err === "string"
          ? err
          : err?.message || "Gagal memperbarui akun anggota.";
      setLocalError(msg);
      onError?.(msg);
    } finally {
      setSubmitting(false);
    }
  };

  const handleQuickToggleStatus = async () => {
    if (!linkedUserId) return;
    const nextActive = status !== "aktif";
    try {
      setSubmitting(true);
      await dispatch(
        setManagedPenggunaActive({
          id: String(linkedUserId),
          isActive: nextActive,
        }),
      ).unwrap();

      setStatus(nextActive ? "aktif" : "non-aktif");
      await Promise.all([
        dispatch(fetchAnggota({ force: true })),
        dispatch(fetchManagedPengguna()),
      ]);
      onSuccess?.(
        `Akun login ${anggota.nama_lengkap || anggota.fullName} telah ${
          nextActive ? "diaktifkan" : "dinonaktifkan"
        }.`,
      );
      onClose();
    } catch (err: any) {
      const msg =
        typeof err === "string"
          ? err
          : err?.message || "Gagal mengubah status akun.";
      setLocalError(msg);
      onError?.(msg);
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <Modal
      isOpen={isOpen}
      onClose={onClose}
      title="Kelola Akun Login & Reset Password Anggota"
      subtitle={`${anggota.nama_lengkap || anggota.fullName} (${
        anggota.nomor_anggota || anggota.memberNumber || "Calon Anggota"
      })`}
      maxWidth="md"
    >
      <form onSubmit={handleSave} className="space-y-4 text-xs">
        {localError && (
          <div className="p-3 rounded-xl bg-rose-50 border border-rose-200 text-rose-800">
            {localError}
          </div>
        )}

        <div className="p-3.5 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] flex items-center justify-between gap-3">
          <div>
            <div className="font-bold text-[#17211C]">
              {anggota.nama_lengkap || anggota.fullName}
            </div>
            <div className="text-[11px] text-[#526158] font-mono">
              NIK: {anggota.nik || "-"} • No:{" "}
              {anggota.nomor_anggota || anggota.memberNumber || "-"}
            </div>
          </div>
          <Badge variant={status === "aktif" ? "success" : "neutral"} size="sm">
            {linkedUserId
              ? status === "aktif"
                ? "Akun Login Aktif"
                : "Akun Nonaktif"
              : "Belum Terhubung Akun"}
          </Badge>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Field label="Nama Tampilan Akun *">
            <TextInput
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Nama lengkap..."
            />
          </Field>

          <Field label="Email Login *">
            <TextInput
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="email@koperasi.id"
            />
          </Field>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Field label="Peran Akses (Role)">
            <SelectInput value={role} onChange={(e) => setRole(e.target.value)}>
              {ROLE_OPTIONS.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </SelectInput>
          </Field>

          <Field label="Status Akun Login">
            <SelectInput
              value={status}
              onChange={(e) =>
                setStatus(e.target.value as "aktif" | "non-aktif")
              }
            >
              <option value="aktif">Aktif (Diizinkan Login)</option>
              <option value="non-aktif">Nonaktif (Blokir Login)</option>
            </SelectInput>
          </Field>
        </div>

        <Field
          label={
            linkedUserId
              ? "Reset Password Baru (Kosongkan jika tidak ingin mengubah password)"
              : "Password Akun Baru *"
          }
          hint="Minimal 6 karakter. Anggota dapat langsung login menggunakan password baru ini."
        >
          <TextInput
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            placeholder={
              linkedUserId
                ? "Ketik password baru untuk reset..."
                : "Minimal 6 karakter..."
            }
          />
        </Field>

        <div className="flex flex-wrap items-center justify-between gap-2 pt-3 border-t border-[#DCE3DE]">
          {linkedUserId ? (
            <Button
              type="button"
              variant={status === "aktif" ? "danger" : "secondary"}
              size="sm"
              disabled={submitting}
              onClick={() => void handleQuickToggleStatus()}
              className="flex items-center gap-1.5"
            >
              {status === "aktif" ? (
                <>
                  <ShieldAlert size={14} />
                  <span>Nonaktifkan Akun</span>
                </>
              ) : (
                <>
                  <UserCheck size={14} />
                  <span>Aktifkan Akun</span>
                </>
              )}
            </Button>
          ) : (
            <span />
          )}

          <div className="flex items-center gap-2 ml-auto">
            <Button
              type="button"
              variant="outline"
              size="sm"
              onClick={onClose}
              disabled={submitting}
            >
              Batal
            </Button>
            <Button
              type="submit"
              variant="primary"
              size="sm"
              disabled={submitting}
              className="flex items-center gap-1.5"
            >
              <KeyRound size={14} />
              <span>
                {submitting ? "Menyimpan..." : "Simpan Pengaturan Akun"}
              </span>
            </Button>
          </div>
        </div>
      </form>
    </Modal>
  );
}
