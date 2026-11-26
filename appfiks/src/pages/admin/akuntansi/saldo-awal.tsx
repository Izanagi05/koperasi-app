import { useMemo, useState } from "react";
import { useModules } from "@/context/ModulesContext";
import { Button } from "@/components/ui/Button";
import { Modal } from "@/components/ui/Modal";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable from "@/components/common/DataTable";
import StatusBadge from "@/components/common/StatusBadge";
import { FormError, MoneyInput, SelectInput } from "@/components/common/Field";
import { useNotice } from "@/hooks/useNotice";
import { validateJournalLines } from "@/services/accountingEngine";
import { rp } from "@/utils/format";
import { useAppDispatch } from "@/store/hooks";
import { saveAkuntansiOpeningBalances } from "@/store/slices/akuntansiSlice";

export default function AdminAkuntansiSaldoAwalPage() {
  const { akuntansi, can } = useModules();
  const dispatch = useAppDispatch();
  const canEdit = can("accounting.manage");
  const [notice, notify] = useNotice();
  const [periodId, setPeriodId] = useState(akuntansi.periods.find((p) => p.status === "OPEN")?.id ?? akuntansi.periods[0]?.id ?? "");
  const [editing, setEditing] = useState<Record<string, { debit: number; credit: number }> | null>(null);
  const [error, setError] = useState("");

  const safePeriods = Array.isArray(akuntansi.periods) ? akuntansi.periods : [];
  const safeJournals = Array.isArray(akuntansi.journals) ? akuntansi.journals : [];
  const safeAccounts = Array.isArray(akuntansi.accounts) ? akuntansi.accounts : [];

  const period = safePeriods.find((p) => String(p.id) === String(periodId));
  const opening = safeJournals.find((j) => String(j.accountingPeriodId) === String(periodId) && j.type === "OPENING_BALANCE" && j.status !== "CANCELLED");
  const rows = useMemo(
    () => safeAccounts.map((a) => ({ a, line: opening?.lines?.find((l) => String(l.accountingAccountId) === String(a.id)) })).filter((r) => r.line),
    [safeAccounts, opening],
  );

  const startEdit = () => {
    setError("");
    const draft: Record<string, { debit: number; credit: number }> = {};
    safeAccounts.filter((a) => a.reportPosition === "BALANCE_SHEET").forEach((a) => {
      const l = opening?.lines?.find((x) => String(x.accountingAccountId) === String(a.id));
      draft[a.id] = { debit: l?.debit ?? 0, credit: l?.credit ?? 0 };
    });
    setEditing(draft);
  };

  const check = editing ? validateJournalLines(Object.entries(editing).map(([id, v]) => ({ accountingAccountId: id, ...v }))) : null;

  const save = async () => {
    if (!editing) return;
    setError("");
    try {
      await dispatch(saveAkuntansiOpeningBalances({
        periodId,
        balances: Object.entries(editing).map(([accountId, value]) => ({ accountId, ...value })),
      })).unwrap();
      notify("Saldo awal disimpan.");
      setEditing(null);
    } catch (error) {
      setError(typeof error === "string" ? error : "Gagal menyimpan saldo awal.");
    }
  };

  return (
    <div className="space-y-6">
      <PageHeader title="Saldo Awal" description="Posisi akun neraca pada awal tahun buku. Jumlah debit harus sama dengan kredit."
        actions={<>
          <SelectInput value={periodId} onChange={(e) => setPeriodId(e.target.value)} className="!w-auto">{safePeriods.map((p) => <option key={p.id} value={p.id}>{p.name}</option>)}</SelectInput>
          {canEdit && period?.status === "OPEN" && <Button size="sm" onClick={startEdit}>Atur Saldo Awal</Button>}
        </>} />
      {notice}
      <Card title={period?.name ?? "Periode"} description={opening ? `Jurnal ${opening.number} • diposting ${opening.postedAt ?? ""}` : "Belum ada saldo awal."} actions={opening && <StatusBadge status={opening.status} />}>
        <DataTable
          rows={rows}
          columns={[
            {
              key: "code",
              header: "Kode Akun",
              render: ({ a }) => <span className="font-mono text-[#09A46E] font-semibold">{a.code}</span>,
            },
            {
              key: "name",
              header: "Nama Akun",
              render: ({ a }) => <span className="font-medium text-[#17211C]">{a.name}</span>,
            },
            {
              key: "debit",
              header: "Debit",
              align: "right",
              render: ({ line }) => <span className="tabular-nums font-semibold">{line?.debit ? rp(line.debit) : "-"}</span>,
            },
            {
              key: "credit",
              header: "Kredit",
              align: "right",
              render: ({ line }) => <span className="tabular-nums font-semibold">{line?.credit ? rp(line.credit) : "-"}</span>,
            },
          ]}
          rowKey={({ a }) => a.id}
          searchText={({ a }) => `${a.code} ${a.name}`}
          searchPlaceholder="Cari kode atau nama akun..."
          pageSize={20}
          emptyTitle="Belum Ada Saldo Awal"
          emptyDescription="Belum ada pencatatan saldo awal akun neraca untuk periode ini."
          footer={
            opening ? (
              <tfoot>
                <tr className="font-bold border-t border-[#DCE3DE] bg-[#F8FAF7]">
                  <td colSpan={2} className="py-3.5 px-4 text-xs font-bold text-[#17211C]">Total Saldo Awal</td>
                  <td className="py-3.5 px-4 text-right tabular-nums text-emerald-800 text-xs font-bold">{rp(opening.totalDebit)}</td>
                  <td className="py-3.5 px-4 text-right tabular-nums text-emerald-800 text-xs font-bold">{rp(opening.totalCredit)}</td>
                </tr>
              </tfoot>
            ) : undefined
          }
        />
      </Card>

      <Modal isOpen={!!editing} onClose={() => setEditing(null)} maxWidth="lg" title="Atur Saldo Awal" subtitle="Isi debit atau kredit per akun neraca.">
        {editing && check && (
          <div className="space-y-3 text-xs">
            <div className="space-y-2">
              {akuntansi.accounts.filter((a) => a.reportPosition === "BALANCE_SHEET").map((a) => (
                <div key={a.id} className="grid grid-cols-[1fr_9rem_9rem] gap-2 items-center">
                  <span className="font-medium"><span className="font-mono text-[#09A46E]">{a.code}</span> {a.name}</span>
                  <MoneyInput placeholder="Debit" value={editing[a.id].debit} onChange={(n) => setEditing({ ...editing, [a.id]: { debit: n, credit: n ? 0 : editing[a.id].credit } })} />
                  <MoneyInput placeholder="Kredit" value={editing[a.id].credit} onChange={(n) => setEditing({ ...editing, [a.id]: { credit: n, debit: n ? 0 : editing[a.id].debit } })} />
                </div>
              ))}
            </div>
            <div className="flex justify-between font-bold border-t border-[#DCE3DE] pt-2"><span>Total</span><span className="tabular-nums">{rp(check.totalDebit)} / {rp(check.totalCredit)}</span></div>
            <div className={`p-2.5 rounded-xl border font-semibold ${check.balanced ? "bg-emerald-50 border-emerald-200 text-emerald-800" : "bg-amber-50 border-amber-200 text-amber-800"}`}>{check.balanced ? "Seimbang." : check.messages[0]}</div>
            <FormError message={error} />
            <div className="flex justify-end gap-2"><Button variant="secondary" size="sm" onClick={() => setEditing(null)}>Batal</Button><Button size="sm" onClick={save}>Simpan</Button></div>
          </div>
        )}
      </Modal>
    </div>
  );
}
