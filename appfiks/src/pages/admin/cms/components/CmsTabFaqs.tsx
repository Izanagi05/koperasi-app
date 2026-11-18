import React, { useState } from "react";
import { Edit3, HelpCircle, Plus, Trash2, X } from "lucide-react";
import type { CmsFaqPayload } from "@/services/api/cmsApi";
import { cmsApi } from "@/services/api/cmsApi";
import { Button } from "@/components/ui/Button";

interface CmsTabFaqsProps {
  faqs: CmsFaqPayload[];
  onChange: (updated: CmsFaqPayload[]) => void;
  onRefresh: () => void;
  showToast: (msg: string, type?: "success" | "error" | "info") => void;
}

export const CmsTabFaqs: React.FC<CmsTabFaqsProps> = ({
  faqs,
  onChange,
  onRefresh,
  showToast,
}) => {
  const [faqQ, setFaqQ] = useState("");
  const [faqA, setFaqA] = useState("");
  const [editingId, setEditingId] = useState<string | null>(null);
  const [editingIdx, setEditingIdx] = useState<number | null>(null);
  const [showFormFaq, setShowFormFaq] = useState(false);

  const handleOpenAdd = () => {
    setEditingId(null);
    setEditingIdx(null);
    setFaqQ("");
    setFaqA("");
    setShowFormFaq(true);
  };

  const handleOpenEdit = (faq: CmsFaqPayload, idx: number) => {
    setEditingId(faq.id || null);
    setEditingIdx(idx);
    setFaqQ(faq.question || "");
    setFaqA(faq.answer || "");
    setShowFormFaq(true);
  };

  const handleSaveFaq = async () => {
    if (!faqQ.trim() || !faqA.trim()) {
      showToast("Pertanyaan dan jawaban wajib diisi", "error");
      return;
    }

    const payload: CmsFaqPayload = {
      id: editingId || undefined,
      question: faqQ.trim(),
      answer: faqA.trim(),
      order_index: editingIdx !== null ? editingIdx + 1 : faqs.length + 1,
      is_active: true,
    };

    try {
      if (editingId && !editingId.startsWith("faq-temp-")) {
        const res = await cmsApi.ubahFaq(editingId, payload);
        const saved = res?.data || { ...payload, id: editingId };
        onChange(
          faqs.map((item, i) =>
            item.id === editingId || i === editingIdx ? saved : item
          )
        );
        showToast("Pertanyaan FAQ berhasil diperbarui!", "success");
      } else if (editingIdx !== null) {
        const updated = faqs.map((item, i) =>
          i === editingIdx ? { ...item, ...payload } : item
        );
        onChange(updated);
        showToast("Pertanyaan FAQ diperbarui di draf", "info");
      } else {
        const res = await cmsApi.tambahFaq(payload);
        const saved = res?.data || { ...payload, id: `faq-${Date.now()}` };
        onChange([...faqs, saved]);
        showToast("Pertanyaan baru berhasil ditambahkan!", "success");
      }
      onRefresh();
    } catch (err) {
      console.warn("Save FAQ error:", err);
      if (editingIdx !== null) {
        onChange(
          faqs.map((item, i) =>
            i === editingIdx ? { ...item, ...payload } : item
          )
        );
      } else {
        onChange([...faqs, { ...payload, id: `faq-temp-${Date.now()}` }]);
      }
      showToast("Tersimpan di draf FAQ", "info");
    }

    setFaqQ("");
    setFaqA("");
    setEditingId(null);
    setEditingIdx(null);
    setShowFormFaq(false);
  };

  const handleDeleteFaq = async (id?: string, idx?: number) => {
    if (!window.confirm("Hapus tanya-jawab ini dari daftar FAQ?")) return;
    try {
      if (id && !id.startsWith("faq-temp-")) {
        await cmsApi.hapusFaq(id);
      }
      onChange(faqs.filter((f, i) => (id ? f.id !== id : i !== idx)));
      showToast("Tanya-jawab berhasil dihapus", "success");
      onRefresh();
    } catch (err) {
      console.warn("Delete FAQ error:", err);
      showToast("Gagal menghapus FAQ dari server", "error");
    }
  };

  return (
    <div className="bg-white p-6 rounded-2xl border border-[#DCE3DE] shadow-xs space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-[#DCE3DE] pb-4">
        <div>
          <h2 className="text-base font-bold text-[#17211C] flex items-center gap-2">
            <HelpCircle className="w-5 h-5 text-stone-600" />
            <span>Pertanyaan yang Sering Diajukan (FAQ)</span>
          </h2>
          <p className="text-xs text-[#526158] mt-0.5">
            Daftar tanya jawab umum untuk membantu calon anggota memahami koperasi.
          </p>
        </div>

        <button
          type="button"
          onClick={handleOpenAdd}
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-emerald-50 text-emerald-800 text-xs font-bold hover:bg-emerald-100 transition-colors cursor-pointer"
        >
          <Plus className="w-3.5 h-3.5" />
          <span>Tambah FAQ Baru</span>
        </button>
      </div>

      {showFormFaq && (
        <div className="p-4 rounded-2xl border-2 border-emerald-200 bg-emerald-50/40 space-y-3">
          <div className="flex items-center justify-between">
            <h4 className="text-xs font-bold text-emerald-950 flex items-center gap-1.5">
              {editingIdx !== null ? (
                <>
                  <Edit3 className="w-4 h-4 text-emerald-700" />
                  <span>Edit Pertanyaan & Jawaban FAQ</span>
                </>
              ) : (
                <>
                  <Plus className="w-4 h-4 text-emerald-700" />
                  <span>Tulis Pertanyaan & Jawaban Baru</span>
                </>
              )}
            </h4>
            <button
              type="button"
              onClick={() => setShowFormFaq(false)}
              className="text-stone-400 hover:text-stone-700 cursor-pointer"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">
              Pertanyaan:
            </label>
            <input
              type="text"
              value={faqQ}
              onChange={(e) => setFaqQ(e.target.value)}
              placeholder="Contoh: Bagaimana cara menjadi anggota koperasi?"
              className="w-full p-2 rounded-xl border border-stone-300 bg-white text-xs text-stone-900 focus:outline-none focus:border-emerald-600"
            />
          </div>
          <div>
            <label className="block text-xs font-bold text-stone-700 mb-1">
              Jawaban:
            </label>
            <textarea
              rows={3}
              value={faqA}
              onChange={(e) => setFaqA(e.target.value)}
              placeholder="Contoh: Silakan mengisi formulir pendaftaran daring dan melakukan setoran simpanan pokok."
              className="w-full p-2 rounded-xl border border-stone-300 bg-white text-xs text-stone-900 focus:outline-none focus:border-emerald-600 resize-none"
            />
          </div>
          <div className="flex justify-end gap-2 pt-1">
            <Button
              variant="outline"
              type="button"
              onClick={() => setShowFormFaq(false)}
              className="text-xs"
            >
              Batal
            </Button>
            <Button
              variant="primary"
              type="button"
              onClick={handleSaveFaq}
              className="text-xs"
            >
              {editingIdx !== null ? "Perbarui FAQ" : "Tambahkan FAQ"}
            </Button>
          </div>
        </div>
      )}

      <div className="space-y-3">
        {faqs.map((faq, idx) => (
          <div
            key={faq.id || idx}
            className="p-4 rounded-xl border border-stone-200 bg-stone-50/50 flex items-start justify-between gap-4"
          >
            <div className="space-y-1.5 flex-1">
              <h4 className="text-xs font-bold text-stone-900 flex items-start gap-2">
                <span className="w-5 h-5 rounded-full bg-emerald-100 text-emerald-800 flex items-center justify-center text-[10px] shrink-0 font-bold mt-0.5">
                  Q
                </span>
                <span>{faq.question}</span>
              </h4>
              <p className="text-xs text-stone-600 pl-7 leading-relaxed">
                {faq.answer}
              </p>
            </div>
            <div className="flex items-center gap-1 shrink-0">
              <button
                type="button"
                onClick={() => handleOpenEdit(faq, idx)}
                className="p-1.5 rounded-lg text-stone-500 hover:bg-emerald-50 hover:text-emerald-700 transition-colors cursor-pointer"
                title="Edit FAQ"
              >
                <Edit3 className="w-4 h-4" />
              </button>
              <button
                type="button"
                onClick={() => handleDeleteFaq(faq.id, idx)}
                className="p-1.5 rounded-lg text-stone-400 hover:bg-rose-50 hover:text-rose-600 transition-colors cursor-pointer"
                title="Hapus FAQ"
              >
                <Trash2 className="w-4 h-4" />
              </button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};
