import { useMemo, useState } from "react";
import { useModules } from "@/context/ModulesContext";
import { Button } from "@/components/ui/Button";
import { IconPrinter } from "@/components/ui/Icons";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable from "@/components/common/DataTable";
import { Field, TextInput } from "@/components/common/Field";
import { buildTrialBalance } from "@/services/accountingEngine";
import { downloadCsv, fmtDate, rp } from "@/utils/format";

export default function AdminAkuntansiNeracaSaldoPage() {
  const { akuntansi } = useModules();
  const [asOf, setAsOf] = useState(akuntansi.periods.find((p) => p.status === "OPEN")?.endDate ?? new Date().toISOString().slice(0, 10));
  const tb = useMemo(() => buildTrialBalance(akuntansi.accounts, akuntansi.journals, asOf), [akuntansi, asOf]);
  const balanced = Math.round(tb.totalDebit) === Math.round(tb.totalCredit);

  return (
    <div className="space-y-6">
      <PageHeader title="Neraca Saldo" description="Saldo seluruh akun dari jurnal yang diposting sampai tanggal terpilih."
        actions={<>
          <Field label="Per tanggal" className="!mb-0"><TextInput type="date" value={asOf} onChange={(e) => setAsOf(e.target.value)} /></Field>
          <Button variant="outline" size="sm" onClick={() => downloadCsv(`neraca-saldo-${asOf}.csv`, [["Kode", "Akun", "Debit", "Kredit"], ...tb.rows.map((r) => [r.accountCode, r.accountName, r.debit, r.credit]), ["", "Total", tb.totalDebit, tb.totalCredit]])}>Unduh CSV</Button>
          <Button variant="outline" size="sm" onClick={() => window.print()} className="flex items-center gap-1.5"><IconPrinter size={16} />Cetak</Button>
        </>} />
      <Card title={`Neraca Saldo per ${fmtDate(asOf)}`} actions={<span className={`text-xs font-bold px-3 py-1 rounded-full border ${balanced ? "bg-emerald-50 border-emerald-200 text-emerald-800" : "bg-rose-50 border-rose-200 text-rose-800"}`}>{balanced ? "SEIMBANG" : `SELISIH ${rp(tb.totalDebit - tb.totalCredit)}`}</span>}>
        <DataTable
          rows={tb.rows}
          columns={[
            {
              key: "accountCode",
              header: "Kode Akun",
              render: (r) => <span className="font-mono font-semibold text-[#09A46E]">{r.accountCode}</span>,
            },
            {
              key: "accountName",
              header: "Nama Akun",
              render: (r) => <span className="font-medium text-[#17211C]">{r.accountName}</span>,
            },
            {
              key: "debit",
              header: "Debit",
              align: "right",
              render: (r) => <span className="tabular-nums font-semibold">{r.debit ? rp(r.debit) : "-"}</span>,
            },
            {
              key: "credit",
              header: "Kredit",
              align: "right",
              render: (r) => <span className="tabular-nums font-semibold">{r.credit ? rp(r.credit) : "-"}</span>,
            },
          ]}
          rowKey={(r) => r.accountingAccountId}
          searchText={(r) => `${r.accountCode} ${r.accountName}`}
          searchPlaceholder="Cari kode atau nama akun..."
          pageSize={25}
          emptyTitle="Belum Ada Data Neraca Saldo"
          footer={
            <tfoot>
              <tr className="font-bold border-t border-[#DCE3DE] bg-[#F8FAF7]">
                <td colSpan={2} className="py-3.5 px-4 text-xs font-bold text-[#17211C]">Jumlah Total</td>
                <td className="py-3.5 px-4 text-right tabular-nums text-emerald-800 text-xs font-bold">{rp(tb.totalDebit)}</td>
                <td className="py-3.5 px-4 text-right tabular-nums text-emerald-800 text-xs font-bold">{rp(tb.totalCredit)}</td>
              </tr>
            </tfoot>
          }
        />
      </Card>
    </div>
  );
}
