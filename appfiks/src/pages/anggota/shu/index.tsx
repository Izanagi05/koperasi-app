import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { ROUTES } from "@/config/routes";
import { useMe } from "@/hooks/useMe";
import { apiRequest } from "@/services/api/client";
import { shuApi } from "@/services/api/shuApi";
import { ensureArray } from "@/utils/array";
import { StatCard } from "@/components/ui/StatCard";
import { EmptyState } from "@/components/ui/EmptyState";
import PageHeader, { Card } from "@/components/common/PageHeader";
import StatusBadge from "@/components/common/StatusBadge";
import NoAnggotaProfile from "@/components/common/NoMemberProfile";
import { paidAmount } from "@/services/ops/shuOps";
import { rp } from "@/utils/format";
import type {
  ShuCalculation,
  ShuPayment,
  ShuPeriod,
  ShuRecipient,
  ShuRecipientComponent,
  ShuSchemeComponent,
} from "@/types/cooperative-modules";

export default function AnggotaShuIndexPage() {
  const { me } = useMe();
  const [loading, setLoading] = useState(true);
  const [periods, setPeriods] = useState<ShuPeriod[]>([]);
  const [calculations, setCalculations] = useState<ShuCalculation[]>([]);
  const [recipients, setRecipients] = useState<ShuRecipient[]>([]);
  const [details, setDetails] = useState<ShuRecipientComponent[]>([]);
  const [payments, setPayments] = useState<ShuPayment[]>([]);
  const [components, setComponents] = useState<ShuSchemeComponent[]>([]);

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

        const calcLists = await Promise.all(
          periodsRes.map((p) =>
            shuApi.calculations(String(p.id)).catch(() => [] as ShuCalculation[]),
          ),
        );
        const allCalcs = calcLists.flat();

        const validMine = recipientsRes.filter((r) => {
          const calc = allCalcs.find(
            (c) => String(c.id) === String(r.calculationId),
          );
          return calc && calc.status !== "CANCELLED";
        });
        const picked =
          validMine.find((r) => {
            const c = allCalcs.find((x) => String(x.id) === String(r.calculationId));
            return c?.status === "APPROVED";
          }) ?? validMine[0];

        let dets: ShuRecipientComponent[] = [];
        let pays: ShuPayment[] = [];
        let comps: ShuSchemeComponent[] = [];
        if (picked) {
          const calc = allCalcs.find(
            (c) => String(c.id) === String(picked.calculationId),
          );
          const embeddedDetails = Array.isArray((picked as any).detail)
            ? ((picked as any).detail as ShuRecipientComponent[])
            : [];
          const [fetchedDets, fetchedPays, fetchedComps] = await Promise.all([
            embeddedDetails.length > 0
              ? Promise.resolve(embeddedDetails)
              : shuApi.recipientDetails(String(picked.id)).catch(() => []),
            shuApi.payments(String(picked.id)).catch(() => []),
            calc?.schemeId
              ? shuApi.components(String(calc.schemeId)).catch(() => [])
              : Promise.resolve([]),
          ]);
          dets = fetchedDets;
          pays = fetchedPays;
          comps = fetchedComps;
        }

        if (!active) return;
        setPeriods(periodsRes);
        setCalculations(allCalcs);
        setRecipients(recipientsRes);
        setDetails(dets);
        setPayments(pays);
        setComponents(comps);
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
  if (loading) {
    return (
      <div className="space-y-4">
        <PageHeader title="SHU Saya" description="Memuat hak Sisa Hasil Usaha Anda..." />
        <Card>
          <div className="py-10 text-center text-xs text-[#7A857F]">
            Mengambil data perhitungan dan rincian SHU...
          </div>
        </Card>
      </div>
    );
  }

  const mine = recipients
    .map((r) => ({
      r,
      calc: calculations.find((c) => String(c.id) === String(r.calculationId))!,
    }))
    .filter((x) => x.calc && x.calc.status !== "CANCELLED");

  const current =
    mine.find((x) => x.calc.status === "APPROVED") ??
    mine.slice().sort((a, b) => (b.calc.version ?? 1) - (a.calc.version ?? 1))[0];

  if (!current) {
    return (
      <EmptyState
        title="Belum Ada SHU"
        description="Hak SHU Anda akan tampil setelah perhitungan tahun buku berjalan disetujui rapat/pengurus."
      />
    );
  }

  const { r, calc } = current;
  const year =
    periods.find((p) => String(p.id) === String(calc.shuPeriodId))?.fiscalYear ?? "-";
  const comps = details.filter(
    (c) => String(c.recipientResultId) === String(r.id),
  );
  const paid = paidAmount(payments, String(r.id));
  const final = calc.status === "APPROVED";
  const net = Number(r.netShu ?? 0);
  const gross = Number(r.grossShu ?? 0);
  const deductions = Number(r.totalDeductions ?? 0);

  return (
    <div className="space-y-6">
      <PageHeader
        title={`SHU Tahun ${year}`}
        description="Sisa Hasil Usaha dibagi berdasarkan simpanan, jasa pinjaman, dan pembelian Anda."
        actions={
          <>
            <StatusBadge status={calc.status} size="md" />
            <Link
              to={ROUTES.anggota.shu.riwayat}
              className="text-xs font-semibold text-[#09A46E] hover:underline"
            >
              Riwayat SHU →
            </Link>
          </>
        }
      />
      {!final && (
        <div className="p-3 rounded-xl bg-amber-50 border border-amber-200 text-xs text-amber-900 font-medium">
          Perhitungan ini belum disetujui, angka dapat berubah.
        </div>
      )}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard label="Hak Bruto" value={rp(gross)} />
        <StatCard label="Potongan" value={rp(deductions)} />
        <StatCard label="Hak Bersih" value={rp(net)} variant="highlight" />
        <StatCard
          label="Sisa Belum Dibayar"
          value={rp(final ? Math.max(0, net - paid) : net)}
          subValue={final ? `dibayar ${rp(paid)}` : "menunggu persetujuan"}
        />
      </div>
      <Card title="Rincian Komponen">
        <div className="overflow-x-auto">
          <table className="w-full text-xs">
            <thead>
              <tr className="border-b border-[#DCE3DE] text-[10px] uppercase tracking-wider text-[#7A857F]">
                <th className="py-2 text-left font-medium">Komponen</th>
                <th className="text-right font-medium">Basis Anda</th>
                <th className="text-right font-medium">Basis Seluruh Anggota</th>
                <th className="text-right font-medium">SHU</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#F0F3EF]">
              {comps.length === 0 ? (
                <tr>
                  <td colSpan={4} className="py-4 text-center text-[#7A857F]">
                    Belum ada rincian komponen.
                  </td>
                </tr>
              ) : (
                comps.map((c) => {
                  const compName =
                    (c as any).komponen?.nama_komponen ||
                    components.find(
                      (k) => String(k.id) === String(c.schemeComponentId),
                    )?.name ||
                    "Komponen";
                  return (
                    <tr key={c.id}>
                      <td className="py-2.5 font-semibold">{compName}</td>
                      <td className="text-right tabular-nums">
                        {rp(c.recipientBasisAmount)}
                      </td>
                      <td className="text-right tabular-nums text-[#526158]">
                        {rp(c.collectiveBasisAmount)}
                      </td>
                      <td className="text-right tabular-nums font-bold">
                        {rp(c.shuAmount)}
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
        <p className="text-[11px] text-[#7A857F] mt-2">
          SHU komponen = basis Anda ÷ basis seluruh anggota × alokasi komponen. Potongan pajak mengikuti aturan koperasi.
        </p>
      </Card>
    </div>
  );
}
