import { COOPERATIVE_INFO } from "@/config/constants/rules";
import { useFinancialStatements } from "@/context/ModulesContext";
import ReportShell from "@/components/common/ReportShell";
import { useReportYear } from "@/hooks/useReportYear";
import { downloadCsv, fmtDate, rp } from "@/utils/format";
import type { BalanceSheetSection } from "@/services/accountingEngine";

function Section({ s }: { s: BalanceSheetSection }) {
  return (
    <div>
      <div className="text-xs font-bold uppercase tracking-wide text-[#17211C] border-b border-[#17211C]/30 pb-1 mb-1">{s.title}</div>
      <table className="w-full text-sm">
        <thead><tr className="text-[10px] uppercase text-[#7A857F]"><th className="text-left font-medium py-1" /><th className="text-right font-medium">Tahun Ini</th><th className="text-right font-medium">Awal Tahun</th></tr></thead>
        <tbody>
          {s.rows.map((r) => (<tr key={r.code}><td className="py-1.5">{r.name}</td><td className="text-right tabular-nums">{rp(r.current)}</td><td className="text-right tabular-nums text-[#7A857F]">{rp(r.previous)}</td></tr>))}
          <tr className="font-bold border-t border-[#17211C]/30"><td className="py-1.5">Jumlah {s.title}</td><td className="text-right tabular-nums">{rp(s.total)}</td><td className="text-right tabular-nums text-[#7A857F]">{rp(s.previousTotal)}</td></tr>
        </tbody>
      </table>
    </div>
  );
}

export default function AdminLaporanNeracaPage() {
  const { years, year, setYear } = useReportYear();
  const { balanceSheet: b } = useFinancialStatements(year, COOPERATIVE_INFO.NAME);

  const liquidRows = b.assets.rows.filter(
    (r) =>
      r.code.startsWith("11") ||
      r.name.toLowerCase().includes("kas") ||
      r.name.toLowerCase().includes("bank"),
  );
  const inventarisRows = b.assets.rows.filter(
    (r) =>
      r.code.startsWith("13") ||
      r.code.startsWith("14") ||
      r.name.toLowerCase().includes("aset") ||
      r.name.toLowerCase().includes("inventaris") ||
      r.name.toLowerCase().includes("penyusutan"),
  );
  const totalKasBank = liquidRows.reduce((s, r) => s + r.current, 0);
  const totalInventaris = inventarisRows.reduce((s, r) => s + r.current, 0);

  const csv = () => downloadCsv(`neraca-${year}.csv`, [["Bagian", "Akun", "Tahun Ini", "Awal Tahun"], ...[b.assets, b.liabilities, b.equity].flatMap((s) => s.rows.map((r) => [s.title, r.name, r.current, r.previous])), ["", "Total Aktiva", b.assets.total, b.assets.previousTotal], ["", "Total Kewajiban & Ekuitas", b.totalLiabilitiesAndEquity, b.previousTotalLiabilitiesAndEquity]]);

  return (
    <ReportShell title="Neraca (Pemisahan Kas/Bank vs Aset Inventaris)" subtitle={`Per ${fmtDate(b.asOfDate)}`} years={years} year={year} onYear={setYear} onCsv={csv}>
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 mb-6 print:hidden">
        <div className="p-4 rounded-2xl bg-emerald-50/70 border border-emerald-200">
          <div className="text-[11px] font-bold uppercase tracking-wider text-emerald-800">
            Kas &amp; Bank (Dana Likuid Simpok &amp; Simwa)
          </div>
          <div className="text-xl font-black font-mono text-emerald-950 mt-1">
            {rp(totalKasBank)}
          </div>
          <div className="text-[11px] text-emerald-700 mt-0.5">
            Mencakup dana likuid Simpanan Pokok, Wajib &amp; Sukarela
          </div>
        </div>
        <div className="p-4 rounded-2xl bg-stone-100 border border-stone-200">
          <div className="text-[11px] font-bold uppercase tracking-wider text-stone-700">
            Aset Tetap &amp; Inventaris (Non-Likuid — Terpisah)
          </div>
          <div className="text-xl font-black font-mono text-stone-900 mt-1">
            {rp(totalInventaris)}
          </div>
          <div className="text-[11px] text-stone-600 mt-0.5">
            Nilai buku aset &amp; inventaris kantor (dipisahkan dari Kas/Bank)
          </div>
        </div>
      </div>
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
        <Section s={b.assets} />
        <div className="space-y-6"><Section s={b.liabilities} /><Section s={b.equity} /></div>
      </div>
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-8 mt-6 pt-4 border-t-2 border-[#17211C]/70 font-bold text-sm">
        <div className="flex justify-between"><span>TOTAL AKTIVA</span><span className="tabular-nums">{rp(b.assets.total)}</span></div>
        <div className="flex justify-between"><span>TOTAL KEWAJIBAN & EKUITAS</span><span className="tabular-nums">{rp(b.totalLiabilitiesAndEquity)}</span></div>
      </div>
      <div className={`mt-4 p-3 rounded-xl border text-xs font-semibold print:hidden ${b.isBalanced ? "bg-emerald-50 border-emerald-200 text-emerald-800" : "bg-rose-50 border-rose-200 text-rose-800"}`}>
        {b.isBalanced ? "Neraca seimbang: Aktiva = Kewajiban + Ekuitas." : `Neraca tidak seimbang (selisih ${rp(b.difference)}). Telusuri ke neraca saldo & jurnal sumber; jangan menambah angka penyeimbang tanpa transaksi.`}
      </div>
      <p className="text-[11px] text-[#7A857F] mt-3 print:hidden">Selama jurnal penutup/alokasi SHU belum diposting, SHU tahun berjalan ditampilkan sebagai baris ekuitas.</p>
    </ReportShell>
  );
}
