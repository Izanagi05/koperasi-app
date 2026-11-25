import { useEffect, useState } from "react";
import { useMe } from "@/hooks/useMe";
import { apiRequest } from "@/services/api/client";
import { shuApi } from "@/services/api/shuApi";
import { ensureArray } from "@/utils/array";
import PageHeader, { Card } from "@/components/common/PageHeader";
import DataTable, { type Column } from "@/components/common/DataTable";
import StatusBadge from "@/components/common/StatusBadge";
import NoAnggotaProfile from "@/components/common/NoMemberProfile";
import { paidAmount } from "@/services/ops/shuOps";
import { rp } from "@/utils/format";
import type {
  ShuCalculation,
  ShuPayment,
  ShuPeriod,
  ShuRecipient,
} from "@/types/cooperative-modules";

export default function AnggotaShuRiwayatPage() {
  const { me } = useMe();
  const [loading, setLoading] = useState(true);
  const [periods, setPeriods] = useState<ShuPeriod[]>([]);
  const [calculations, setCalculations] = useState<ShuCalculation[]>([]);
  const [recipients, setRecipients] = useState<ShuRecipient[]>([]);
  const [payments, setPayments] = useState<ShuPayment[]>([]);

  const memberId = me ? String((me as any).id_anggota ?? me.id ?? "") : "";

  useEffect(() => {
    if (!memberId) {
      setLoading(false);
      return;
    }

    let active = true;
    const load = async () => {
      setLoading(true);
      try {
        const [periodsRes, recipientsRes] = await Promise.all([
          shuApi.periods().catch(() => [] as ShuPeriod[]),
          apiRequest<any>(
            `/hasil-shu-penerima?id_anggota=${encodeURIComponent(memberId)}&all=1`,
          )
            .then((res) => ensureArray<ShuRecipient>(res))
            .catch(() => [] as ShuRecipient[]),
        ]);

        const [calcLists, payLists] = await Promise.all([
          Promise.all(
            periodsRes.map((p) =>
              shuApi.calculations(String(p.id)).catch(() => [] as ShuCalculation[]),
            ),
          ),
          Promise.all(
            recipientsRes.map((r) =>
              shuApi.payments(String(r.id)).catch(() => [] as ShuPayment[]),
            ),
          ),
        ]);

        if (!active) return;
        setPeriods(periodsRes);
        setCalculations(calcLists.flat());
        setRecipients(recipientsRes);
        setPayments(payLists.flat());
      } finally {
        if (active) setLoading(false);
      }
    };

    void load();
    return () => {
      active = false;
    };
  }, [memberId]);

  if (!me) return <NoAnggotaProfile />;

  const calcOf = (r: ShuRecipient) =>
    calculations.find((c) => String(c.id) === String(r.calculationId));

  const rows = recipients.filter(
    (r) => calcOf(r)?.status !== "CANCELLED",
  );

  const columns: Column<ShuRecipient>[] = [
    {
      key: "y",
      header: "Tahun",
      render: (r) => {
        const yr =
          periods.find(
            (p) => String(p.id) === String(calcOf(r)?.shuPeriodId ?? r.calculationId),
          )?.fiscalYear ?? "-";
        return (
          <span className="font-semibold">
            SHU {yr} (v{calcOf(r)?.version ?? 1})
          </span>
        );
      },
    },
    { key: "g", header: "Bruto", align: "right", render: (r) => rp(r.grossShu ?? 0) },
    { key: "d", header: "Potongan", align: "right", render: (r) => rp(r.totalDeductions ?? 0) },
    {
      key: "n",
      header: "Bersih",
      align: "right",
      render: (r) => <span className="font-bold tabular-nums">{rp(r.netShu ?? 0)}</span>,
    },
    {
      key: "p",
      header: "Dibayar",
      align: "right",
      render: (r) => rp(paidAmount(payments, String(r.id))),
    },
    {
      key: "s",
      header: "Status",
      render: (r) => (
        <StatusBadge
          status={
            calcOf(r)?.status === "APPROVED"
              ? r.paymentStatus
              : (calcOf(r)?.status ?? "DRAFT")
          }
        />
      ),
    },
  ];
  return (
    <div className="space-y-6">
      <PageHeader title="Riwayat SHU" description="Hak SHU Anda dari tahun ke tahun." />
      <Card>
        <DataTable
          rows={rows}
          columns={columns}
          rowKey={(r) => String(r.id)}
          loading={loading}
          emptyTitle="Belum Ada Riwayat SHU"
        />
      </Card>
    </div>
  );
}
