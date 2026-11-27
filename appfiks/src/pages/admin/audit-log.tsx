import { useState } from "react";
import { Badge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { Button } from "@/components/ui/Button";
import { BaseTable, type BaseTableColumn, type BaseTableFilter } from "@/components/ui/BaseTable";
import {
  IconLogAudit,
  IconShield,
} from "@/components/ui/Icons";
import { useAppDispatch, useAppSelector } from "@/store/hooks";
import { fetchLogAuditLogs } from "@/store/slices/logAuditSlice";
import { AuditTrailSkeleton } from "@/components/ui/Skeleton";
import type { LogAuditTrailRecord } from "@/types/cooperative-modules";

export default function AdminLogAuditLogPage() {
  const dispatch = useAppDispatch();
  const { records: logAuditLogs, loading, error } = useAppSelector(
    (state) => state.logAudit,
  );

  const [selectedLog, setSelectedLog] = useState<LogAuditTrailRecord | null>(null);

    const filters: BaseTableFilter[] = [
      { value: "ALL", label: "Semua Modul", all: true },
      { value: "ANGGOTA", label: "Anggota" },
      { value: "SIMPANAN", label: "Simpanan" },
      { value: "PINJAMAN", label: "Pinjaman" },
      { value: "KAS", label: "Kas & Bank" },
      { value: "AKUNTANSI", label: "Akuntansi" },
      { value: "PENGGUNA", label: "Pengguna" },
    ];

      const columns: BaseTableColumn<LogAuditTrailRecord>[] = [
        {
          key: "createdAt",
          header: "Waktu Transaksi",
          render: (log) => (
            <span className="font-mono text-xs text-[#526158] whitespace-nowrap">
              {log.createdAt}
            </span>
          ),
        },
        {
          key: "userId",
          header: "Petugas Pelaksana",
          render: (log) => (
            <span className="font-semibold text-[#17211C] whitespace-nowrap">
              {log.userId ?? "Tidak diketahui"}
            </span>
          ),
        },
        {
          key: "module",
          header: "Modul",
          render: (log) => (
            <Badge variant="neutral" size="sm">
              {log.module}
            </Badge>
          ),
        },
        {
          key: "action",
          header: "Tindakan",
          render: (log) => {
            let variant: "info" | "warning" | "success" | "emerald" | "neutral" = "neutral";
            if (log.action === "CREATE") variant = "info";
            else if (log.action === "VERIFY" || log.action === "EXTEND") variant = "warning";
            else if (log.action === "APPROVE") variant = "success";
            else if (log.action === "DISBURSE") variant = "emerald";

        return(
          <Badge variant = { variant } size = "sm" >
              { log.action }
          </Badge >
        );
},
    },
{
  key: "dataId",
    header: "ID Data Terkait",
      render: (log) => (
        <span className="text-xs text-[#17211C] font-mono">
          {log.dataId ? log.dataId : "—"}
        </span>
      ),
    },
{
  key: "ipAddress",
    header: "IP Address",
      render: (log) => (
        <span className="text-xs text-[#526158] font-mono whitespace-nowrap">
          {log.ipAddress ?? "—"}
        </span>
      ),
    },
{
  key: "actionBtn",
    header: "Aksi",
      align: "right",
        render: (log) => (
          <button
            type="button"
            onClick={(e) => {
              e.stopPropagation();
              setSelectedLog(log);
            }}
            className="text-xs text-[#09A46E] font-semibold hover:underline cursor-pointer"
          >
            Detail ↗
          </button>
        ),
    },
  ];

if (loading && logAuditLogs.length === 0) {
  return <AuditTrailSkeleton />;
}

return (
  <div className="space-y-6">
    {/* Header */}
    <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 bg-white p-6 rounded-2xl border border-[#DCE3DE] shadow-xs">
      <div>
        <h1 className="text-2xl font-bold text-[#17211C] tracking-tight">
          Audit Trail & Log Akuntabilitas
        </h1>
        <p className="text-xs sm:text-sm text-[#526158] mt-0.5">
          Rekam jejak aktivitas transaksi dan mutasi server yang tercatat secara atomik.
        </p>
      </div>

        <div className="flex items-center gap-2">
          <span className="font-mono text-[11px] bg-[#F8FAF7] px-3 py-1.5 rounded-xl border border-[#DCE3DE] text-[#09A46E] font-semibold flex items-center gap-1.5 shadow-2xs">
            <IconShield size={14} />
            AUDIT_SERVER_VERIFIED
          </span>
        </div>
      </div>

          {error && (
            <div role="alert" className="rounded-xl border border-rose-200 bg-rose-50 p-4 text-sm text-rose-800">
              Gagal memuat log audit: {error}
            </div>
          )}

                {/* Base Table */}
                <BaseTable<LogAuditTrailRecord>
                  title="Daftar Log Aktivitas"
                  description="Semua catatan mutasi data, approval, dan aktivitas pengurus tercatat di sini."
                  data={logAuditLogs}
                  columns={columns}
                  rowKey={(log) => log.id}
                  searchableText={(log) =>
                    `${log.userId ?? ""} ${log.tableName ?? ""} ${log.dataId ?? ""} ${log.action} ${log.module}`
                  }
                  searchPlaceholder="Cari petugas, modul, atau ID data..."
                  filters={filters}
                  getFilterValue={(log) => log.module}
                  defaultFilterValue="ALL"
                  onRefresh={async () => {
                    await dispatch(fetchLogAuditLogs());
                  }}
                  loading={loading}
                  loadingLabel="Memuat log audit..."
                  emptyIcon={<IconLogAudit size={32} />}
                  emptyTitle="Tidak Ada Rekam Jejak"
                  emptyDescription="Belum ada catatan aktivitas yang sesuai dengan filter atau kata kunci."
                  onRowClick={(log) => setSelectedLog(log)}
                />

        {/* Modal Detail Log */}
        <Modal
          isOpen={!!selectedLog}
          onClose={() => setSelectedLog(null)}
          title="Detail Rekam Jejak Audit Log"
          subtitle={
            selectedLog
              ? `ID: ${selectedLog.id} • ${selectedLog.createdAt}`
              : ""
          }
        >
          {selectedLog && (
            <div className="space-y-4 text-xs">
                <div className="p-3.5 rounded-xl bg-[#F8FAF7] border border-[#DCE3DE] space-y-2">
                  <div>
                    ID Petugas: <strong>{selectedLog.userId ?? "Tidak diketahui"}</strong>
                  </div>

                  <div>
                    Tabel Database: <strong>{selectedLog.tableName ?? "—"}</strong>
                  </div>

                  <div>
                    Modul / Aksi:{" "}
                    <span className="font-mono text-emerald-800 font-semibold">
                      {selectedLog.module} / {selectedLog.action}
                    </span>
                  </div>

                  <div>
                    ID Data Terkait:{" "}
                    <span className="font-mono text-[#09A46E] font-semibold">
                      {selectedLog.dataId ?? "—"}
                    </span>
                  </div>

                  <div>
                    IP Address:{" "}
                    <span className="font-mono text-[#526158]">
                      {selectedLog.ipAddress ?? "—"}
                    </span>
                  </div>
                </div>

                {selectedLog.previousData !== undefined && (
                  <div className="space-y-1">
                      <div className="font-semibold text-[#526158]">Data sebelumnya (Snapshot Lama)</div>
                      <pre className="overflow-auto rounded-xl bg-stone-900 p-3 text-[11px] text-stone-100 max-h-48">
                        {JSON.stringify(selectedLog.previousData, null, 2)}
                      </pre>
                  </div>
                )}
                {selectedLog.nextData !== undefined && (
                  <div className="space-y-1">
                      <div className="font-semibold text-[#526158]">Data berikutnya (Snapshot Baru)</div>
                      <pre className="overflow-auto rounded-xl bg-stone-900 p-3 text-[11px] text-stone-100 max-h-48">
                        {JSON.stringify(selectedLog.nextData, null, 2)}
                      </pre>
                  </div>
                )}

                <div className="flex justify-end pt-2">
                  <Button
                    variant="secondary"
                    size="sm"
                    onClick={() => setSelectedLog(null)}
                  >
                    Tutup
                  </Button>
                </div>
              </div>
        )}
            </Modal>
    </div>
      );
}
