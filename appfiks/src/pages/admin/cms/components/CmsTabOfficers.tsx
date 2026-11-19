import React, { useState } from "react";
import { Edit3, Plus, Trash2, Users } from "lucide-react";
import type { CmsOfficerPayload } from "@/services/api/cmsApi";
import { cmsApi } from "@/services/api/cmsApi";
import { Button } from "@/components/ui/Button";
import { Modal } from "@/components/ui/Modal";
import { resolveImageUrl } from "@/utils/imageUrl";
import { CmsImageUploader } from "./CmsImageUploader";

interface CmsTabOfficersProps {
  officers: CmsOfficerPayload[];
  onChange: (updated: CmsOfficerPayload[]) => void;
  onRefresh: () => void;
  showToast: (msg: string, type?: "success" | "error" | "info") => void;
}

const ROLE_DEFAULTS: Record<
  string,
  { roleTag: string; badgeColor: string; duty: string }
> = {
  ketua: {
    roleTag: "Pimpinan Eksekutif Tertinggi",
    badgeColor: "emerald",
    duty: "Penanggung jawab umum arah kebijakan strategis, legalitas operasional, dan representasi resmi koperasi.",
  },
  pengawas: {
    roleTag: "Pengawas Independen",
    badgeColor: "purple",
    duty: "Pengawasan independen kepatuhan anggaran dasar, transparansi tata kelola keuangan, dan persiapan audit RAT.",
  },
  sekretaris: {
    roleTag: "Administrasi & Keanggotaan",
    badgeColor: "blue",
    duty: "Pengelolaan tata usaha organisasi, verifikasi dokumen fisik pendaftaran anggota, dan inventaris aset kantor.",
  },
  bendahara: {
    roleTag: "Pengelola Arus Kas & Bank",
    badgeColor: "amber",
    duty: "Pengelolaan buku kas dan bank, pencatatan simpanan pokok/wajib anggota, dan verifikasi pencairan pinjaman.",
  },
  pengurus: {
    roleTag: "Pengurus Operasional",
    badgeColor: "emerald",
    duty: "Pelaksanaan operasional unit usaha, pelayanan anggota, dan koordinasi lapangan.",
  },
};

export const CmsTabOfficers: React.FC<CmsTabOfficersProps> = ({
  officers,
  onChange,
  onRefresh,
  showToast,
}) => {
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [form, setForm] = useState<CmsOfficerPayload>({
    fullName: "",
    positionTitle: "",
    role: "pengurus",
    roleTag: "Pengurus Operasional",
    avatarUrl:
      "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=200&h=200&fit=crop&crop=face",
    duty: "",
    skNumber: "SK-05/KOP-PMI/V/2023",
    termStartYear: 2023,
    termEndYear: 2028,
    badgeColor: "emerald",
    displayOrder: 1,
    isPublicDisplayed: true,
    status: "ACTIVE",
  });

  const handleOpenAdd = () => {
    setEditingId(null);
    setForm({
      fullName: "",
      positionTitle: "",
      role: "pengurus",
      roleTag: "Pengurus Operasional",
      avatarUrl:
        "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=200&h=200&fit=crop&crop=face",
      duty: ROLE_DEFAULTS.pengurus.duty,
      skNumber: `SK-0${(officers?.length || 0) + 1}/KOP-PMI/V/2023`,
      termStartYear: 2023,
      termEndYear: 2028,
      badgeColor: "emerald",
      displayOrder: (officers?.length || 0) + 1,
      isPublicDisplayed: true,
      status: "ACTIVE",
    });
    setIsModalOpen(true);
  };

  const handleOpenEdit = (off: CmsOfficerPayload) => {
    setEditingId(off.id || `off-${off.fullName}`);
    setForm({ ...off });
    setIsModalOpen(true);
  };

  const handleSaveModal = async (e: React.FormEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (!form.fullName.trim() || !form.positionTitle.trim()) {
      showToast("Nama lengkap dan jabatan pengurus wajib diisi", "error");
      return;
    }

    try {
      if (editingId && !editingId.startsWith("off-temp-")) {
        const res = await cmsApi.ubahPengurus(editingId, form);
        const saved = res?.data || { ...form, id: editingId };
        onChange(
          officers.map((item) => (item.id === editingId ? saved : item))
        );
      } else {
        const res = await cmsApi.tambahPengurus(form);
        const saved = res?.data || { ...form, id: `off-${Date.now()}` };
        onChange([...officers, saved]);
      }
      showToast(
        editingId
          ? "Data pengurus berhasil diperbarui dan dipublikasikan!"
          : "Pengurus baru berhasil ditambahkan dan dipublikasikan!",
        "success"
      );
      onRefresh();
      setIsModalOpen(false);
    } catch (err: any) {
      console.warn("Save officer error:", err);
      const updated = editingId
        ? officers.map((item) => (item.id === editingId ? { ...form } : item))
        : [...officers, { ...form, id: `off-temp-${Date.now()}` }];
      onChange(updated);
      setIsModalOpen(false);
      showToast(
        "Tersimpan di draf pengurus. Klik Simpan Perubahan untuk mempublikasikan.",
        "info"
      );
    }
  };

  const handleDelete = async (id?: string) => {
    if (!id) return;
    if (!window.confirm("Hapus data pengurus ini dari daftar organisasi?"))
      return;
    try {
      if (!id.startsWith("off-temp-")) {
        await cmsApi.hapusPengurus(id);
      }
      onChange(officers.filter((o) => o.id !== id));
      showToast("Pengurus berhasil dihapus", "success");
      onRefresh();
    } catch (err) {
      console.warn("Delete officer error:", err);
      showToast("Gagal menghapus pengurus dari server", "error");
    }
  };

  return (
    <>
      <div className="bg-white p-6 rounded-2xl border border-[#DCE3DE] shadow-xs space-y-6">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-[#DCE3DE] pb-4">
          <div>
            <h2 className="text-base font-bold text-[#17211C] flex items-center gap-2">
              <Users className="w-5 h-5 text-emerald-700" />
              <span>Struktur Pengurus & Dewan Pengawas</span>
            </h2>
            <p className="text-xs text-[#526158] mt-0.5">
              Daftar tokoh pimpinan, bendahara, sekretaris, dan pengawas koperasi yang tampil di publik.
            </p>
          </div>

          <button
            type="button"
            onClick={handleOpenAdd}
            className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-emerald-700 text-white text-xs font-bold hover:bg-emerald-800 transition-colors cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            <span>Tambah Pengurus Baru</span>
          </button>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {officers.map((off) => (
            <div
              key={off.id || off.fullName}
              className="p-4 rounded-2xl border border-stone-200 bg-stone-50/70 hover:bg-white transition-all shadow-2xs flex flex-col justify-between"
            >
              <div>
                <div className="flex items-start gap-3">
                  <img
                    src={resolveImageUrl(
                      off.avatarUrl,
                      "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=200&h=200&fit=crop"
                    )}
                    alt={off.fullName}
                    className="w-12 h-12 rounded-xl object-cover border border-stone-300 shrink-0"
                    onError={(e) => {
                      (e.target as HTMLImageElement).src =
                        "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=200&h=200&fit=crop";
                    }}
                  />
                  <div className="min-w-0 flex-1">
                    <span className="text-[10px] font-bold uppercase tracking-wider text-emerald-800 bg-emerald-100/70 px-2 py-0.5 rounded-full inline-block mb-1">
                      {off.roleTag || off.role}
                    </span>
                    <h4 className="text-xs font-bold text-stone-900 truncate">
                      {off.fullName}
                    </h4>
                    <p className="text-[11px] font-semibold text-emerald-800 truncate">
                      {off.positionTitle}
                    </p>
                  </div>
                </div>

                {off.duty && (
                  <p className="mt-2.5 text-[11px] text-stone-600 line-clamp-2 leading-relaxed">
                    {off.duty}
                  </p>
                )}
              </div>

              <div className="mt-3 pt-3 border-t border-stone-200 flex items-center justify-between text-[11px] text-stone-500">
                <div className="truncate pr-2">
                  <span className="font-mono text-[10px] block text-stone-400">
                    {off.skNumber || "SK Pengurus Resmi"}
                  </span>
                  <span>
                    Periode: {off.termStartYear} – {off.termEndYear}
                  </span>
                </div>
                <div className="flex items-center gap-1 shrink-0">
                  <button
                    type="button"
                    onClick={() => handleOpenEdit(off)}
                    className="p-1.5 rounded-lg text-stone-600 hover:bg-emerald-50 hover:text-emerald-700 cursor-pointer"
                    title="Edit Pengurus"
                  >
                    <Edit3 className="w-3.5 h-3.5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDelete(off.id)}
                    className="p-1.5 rounded-lg text-stone-600 hover:bg-rose-50 hover:text-rose-600 cursor-pointer"
                    title="Hapus Pengurus"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {isModalOpen && (
        <Modal
          isOpen={isModalOpen}
          onClose={() => setIsModalOpen(false)}
          title={editingId ? "Edit Data Pengurus" : "Tambah Pengurus Baru"}
        >
          <form onSubmit={handleSaveModal} className="space-y-4">
            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Nama Lengkap & Gelar *
              </label>
              <input
                type="text"
                required
                value={form.fullName}
                onChange={(e) => setForm({ ...form, fullName: e.target.value })}
                placeholder="Contoh: Drs. H. Bambang Soedirman, M.M."
                className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none"
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Jabatan Organisasi *
                </label>
                <input
                  type="text"
                  required
                  value={form.positionTitle}
                  onChange={(e) =>
                    setForm({ ...form, positionTitle: e.target.value })
                  }
                  placeholder="Contoh: Ketua Pengurus"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Kategori Peran *
                </label>
                <select
                  value={form.role}
                  onChange={(e) => {
                    const newRole = e.target.value as CmsOfficerPayload["role"];
                    const def = ROLE_DEFAULTS[newRole] || ROLE_DEFAULTS.pengurus;
                    setForm({
                      ...form,
                      role: newRole,
                      roleTag: form.roleTag || def.roleTag,
                      badgeColor: def.badgeColor,
                    });
                  }}
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none bg-white"
                >
                  <option value="ketua">Ketua Pengurus</option>
                  <option value="pengawas">Badan Pengawas</option>
                  <option value="sekretaris">Sekretaris</option>
                  <option value="bendahara">Bendahara</option>
                  <option value="pengurus">Pengurus Operasional</option>
                </select>
              </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Label Tag Peran
                </label>
                <input
                  type="text"
                  value={form.roleTag || ""}
                  onChange={(e) =>
                    setForm({ ...form, roleTag: e.target.value })
                  }
                  placeholder="Contoh: Pimpinan Eksekutif Tertinggi"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>

              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Nomor SK Pengangkatan
                </label>
                <input
                  type="text"
                  value={form.skNumber || ""}
                  onChange={(e) =>
                    setForm({ ...form, skNumber: e.target.value })
                  }
                  placeholder="Contoh: SK-01/KOP-PMI/V/2023"
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs font-mono focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-bold text-stone-700 mb-1">
                Deskripsi Tugas & Tanggung Jawab
              </label>
              <textarea
                rows={2}
                value={form.duty || ""}
                onChange={(e) => setForm({ ...form, duty: e.target.value })}
                placeholder="Penjelasan tugas dan wewenang pengurus..."
                className="w-full p-2.5 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none resize-none"
              />
            </div>

            <CmsImageUploader
              label="Foto Profil Pengurus"
              value={form.avatarUrl || ""}
              onChange={(val) => setForm({ ...form, avatarUrl: val })}
              recommendation="Rekomendasi: Format rasio 1:1 persegi pasfoto wajah resmi."
              previewAspect="square"
            />

            <div className="grid grid-cols-3 gap-3">
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Awal Periode
                </label>
                <input
                  type="number"
                  value={form.termStartYear || 2023}
                  onChange={(e) =>
                    setForm({
                      ...form,
                      termStartYear: parseInt(e.target.value, 10) || 2023,
                    })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Akhir Periode
                </label>
                <input
                  type="number"
                  value={form.termEndYear || 2028}
                  onChange={(e) =>
                    setForm({
                      ...form,
                      termEndYear: parseInt(e.target.value, 10) || 2028,
                    })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-stone-700 mb-1">
                  Warna Badge
                </label>
                <select
                  value={form.badgeColor || "emerald"}
                  onChange={(e) =>
                    setForm({ ...form, badgeColor: e.target.value })
                  }
                  className="w-full h-10 px-3 rounded-xl border border-stone-300 text-xs focus:ring-2 focus:ring-emerald-500 focus:outline-none bg-white"
                >
                  <option value="emerald">Hijau (Emerald)</option>
                  <option value="purple">Ungu (Purple)</option>
                  <option value="blue">Biru (Blue)</option>
                  <option value="amber">Kuning (Amber)</option>
                  <option value="stone">Abu-abu (Stone)</option>
                </select>
              </div>
            </div>

            <div className="flex justify-end gap-2 pt-3 border-t border-stone-100">
              <Button
                variant="outline"
                type="button"
                onClick={() => setIsModalOpen(false)}
              >
                Batal
              </Button>
              <Button variant="primary" type="submit">
                {editingId ? "Perbarui Pengurus" : "Simpan Pengurus"}
              </Button>
            </div>
          </form>
        </Modal>
      )}
    </>
  );
};
