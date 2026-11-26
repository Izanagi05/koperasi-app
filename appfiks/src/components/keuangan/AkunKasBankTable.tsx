import React from "react";
import { Badge } from "@/components/ui/Badge";
import { Button } from "@/components/ui/Button";
import { IconPlus } from "@/components/ui/Icons";
import { Card } from "@/components/common/PageHeader";
import DataTable, { type Column } from "@/components/common/DataTable";
import { cashBalance } from "@/services/ops/financeOps";
import { rp } from "@/utils/format";
import type { CashBankAccount, KeuanganTransaksi } from "@/types/cooperative-modules";

interface Props {
  accounts: CashBankAccount[];
  transactions: KeuanganTransaksi[];
  selectedAccountId?: string;
  canEdit?: boolean;
  onSelectAccount?: (id: string) => void;
  onEditAccount?: (account: CashBankAccount) => void;
  onAddAccount?: () => void;
}

export const AkunKasBankTable: React.FC<Props> = ({
  accounts,
  transactions,
  selectedAccountId,
  canEdit = false,
  onSelectAccount,
  onEditAccount,
  onAddAccount,
}) => {
  const columns: Column<CashBankAccount>[] = [
    {
      key: "name",
      header: "Nama Akun & Kode",
      render: (a) => (
        <div>
          <div className="font-semibold text-[#17211C]">
            {a.name}
            {selectedAccountId === a.id && (
              <span className="ml-2 text-[10px] bg-emerald-100 text-emerald-800 font-bold px-1.5 py-0.5 rounded">
                Terpilih
              </span>
            )}
          </div>
          <div className="text-[11px] text-[#7A857F] font-mono">
            {a.code}
            {a.accountNumber ? ` • ${a.accountNumber}` : ""}
            {a.accountOwner ? ` (${a.accountOwner})` : ""}
          </div>
        </div>
      ),
    },
    {
      key: "type",
      header: "Jenis",
      render: (a) => (
        <Badge variant={a.type === "BANK" ? "info" : "neutral"} size="sm">
          {a.type === "BANK" ? "Bank" : "Kas Tunai"}
        </Badge>
      ),
    },
    {
      key: "openingBalance",
      header: "Saldo Awal",
      align: "right",
      render: (a) => (
        <span className="tabular-nums text-[#526158]">
          {rp(a.openingBalance ?? 0)}
        </span>
      ),
    },
    {
      key: "currentBalance",
      header: "Saldo Saat Ini",
      align: "right",
      render: (a) => {
        const currentBalance = cashBalance(
          transactions,
          a.id,
          a.openingBalance,
          a.openingBalanceDate,
        );
        return (
          <span className="font-bold text-emerald-800 tabular-nums">
            {rp(currentBalance)}
          </span>
        );
      },
    },
    {
      key: "status",
      header: "Status",
      align: "center",
      render: (a) => (
        <Badge variant={a.isActive ? "success" : "neutral"} size="sm">
          {a.isActive ? "Aktif" : "Nonaktif"}
        </Badge>
      ),
    },
    {
      key: "actions",
      header: "Aksi",
      align: "right",
      render: (a) => (
        <div className="flex items-center justify-end gap-2" onClick={(e) => e.stopPropagation()}>
          {onSelectAccount && (
            <button
              type="button"
              onClick={() => onSelectAccount(a.id)}
              className="text-[#09A46E] hover:underline cursor-pointer font-semibold text-xs"
            >
              Lihat Mutasi
            </button>
          )}
          {canEdit && onEditAccount && (
            <button
              type="button"
              onClick={() => onEditAccount(a)}
              className="text-[#526158] hover:text-[#17211C] hover:underline cursor-pointer font-medium text-xs ml-1"
            >
              Ubah
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <Card
      title="Rekening Kas & Bank"
      description="Daftar akun penyimpanan kas tunai dan rekening bank operasional koperasi."
      actions={
        onAddAccount && canEdit && (
          <Button size="sm" onClick={onAddAccount} className="flex items-center gap-1.5 text-xs">
            <IconPlus size={14} />
            Tambah Akun
          </Button>
        )
      }
    >
      <DataTable
        rows={accounts}
        columns={columns}
        rowKey={(a) => a.id}
        searchText={(a) => `${a.name} ${a.code} ${a.accountNumber ?? ""} ${a.accountOwner ?? ""}`}
        searchPlaceholder="Cari nama, kode akun, atau nomor rekening..."
        emptyTitle="Belum Ada Akun Kas/Bank"
        emptyDescription="Belum ada akun kas atau rekening bank yang terdaftar di sistem."
        onRowClick={onSelectAccount ? (a) => onSelectAccount(a.id) : undefined}
      />
    </Card>
  );
};

export default AkunKasBankTable;
