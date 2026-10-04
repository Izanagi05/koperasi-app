import { Eye, Pencil, Trash2 } from "lucide-react";

/** Tombol aksi baris. Kirim hanya handler yang dibutuhkan; yang tidak dikirim tidak tampil. */
export default function RowActions({ onView, onEdit, onDelete }: { onView?: () => void; onEdit?: () => void; onDelete?: () => void }) {
  return (
    <div className="inline-flex gap-1">
      {onView && <button title="Lihat" onClick={onView} className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100"><Eye size={16} /></button>}
      {onEdit && <button title="Ubah" onClick={onEdit} className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100"><Pencil size={16} /></button>}
      {onDelete && <button title="Hapus" onClick={onDelete} className="rounded-lg p-1.5 text-red-500 hover:bg-red-50"><Trash2 size={16} /></button>}
    </div>
  );
}
