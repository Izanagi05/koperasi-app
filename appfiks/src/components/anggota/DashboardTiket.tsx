import React, { useState } from 'react';
import { AlertTriangle, Lock } from 'lucide-react';
import { Badge } from '@/components/ui/Badge';
import {
  IconClock,
  IconBuilding,
  IconAlertCircle,
} from '@/components/ui/Icons';
import { COOPERATIVE_INFO } from '@/config/constants/rules';

interface DashboardTiketProps {
  nomorRegistrasi: string;
  namaLengkap: string;
  email?: string;
  nik?: string;
  phone?: string;
  memberId?: string | number;
  statusKeanggotaan?: string;
  onRefresh?: () => void;
}

export const DashboardTiket: React.FC<DashboardTiketProps> = ({
  nomorRegistrasi,
  namaLengkap,
  email,
  nik,
  phone,
  statusKeanggotaan,
}) => {
  const [copied, setCopied] = useState(false);

  const normalizedStatus = String(statusKeanggotaan || '').toLowerCase();
  const isMenungguVerifikasi =
    normalizedStatus === 'menunggu_verifikasi' ||
    normalizedStatus === 'pending' ||
    normalizedStatus === 'menunggu_revisi';

  const handleCopy = () => {
    navigator.clipboard.writeText(nomorRegistrasi);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div className="max-w-4xl mx-auto space-y-6">
      {/* Header Banner */}
      <div className="bg-gradient-to-r from-emerald-800 via-emerald-700 to-teal-800 rounded-3xl p-6 sm:p-8 text-white shadow-lg relative overflow-hidden">
        <div className="absolute right-0 top-0 translate-x-8 -translate-y-8 w-64 h-64 bg-white/10 rounded-full blur-2xl pointer-events-none" />
        <div className="relative z-10 flex flex-col md:flex-row items-start md:items-center justify-between gap-6">
          <div className="space-y-2">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-amber-400/20 border border-amber-300/30 text-amber-200 text-xs font-semibold">
              <IconClock size={14} className="text-amber-300" />
              Status: {isMenungguVerifikasi ? 'Menunggu Verifikasi Berkas (Sekretaris)' : 'Menunggu Setoran SP Awal'}
            </div>
            <h1 className="text-2xl sm:text-3xl font-extrabold tracking-tight">
              Tiket Registrasi Calon Anggota
            </h1>
            <p className="text-xs sm:text-sm text-emerald-100 max-w-xl leading-relaxed">
              {isMenungguVerifikasi ? (
                <>
                  Selamat datang, <strong>{namaLengkap}</strong>! Data pendaftaran Anda sedang dalam proses verifikasi oleh Sekretaris / Ketua Koperasi. Form pembayaran Simpanan Pokok awal <strong>Rp 100.000</strong> akan otomatis terbuka setelah berkas Anda diverifikasi (status berubah ke <strong>Menunggu SP</strong>).
                </>
              ) : (
                <>
                  Selamat datang, <strong>{namaLengkap}</strong>! Berkas Anda telah diverifikasi. Selesaikan setoran Simpanan Pokok awal sebesar <strong>Rp 100.000</strong> untuk mengaktifkan akun resmi ke <strong>Level 1 (Aktif Dasar)</strong>.
                </>
              )}
            </p>
          </div>

          <div className="bg-white/10 backdrop-blur-md rounded-2xl p-4 border border-white/20 text-center shrink-0 w-full sm:w-auto">
            <div className="text-[11px] text-emerald-200 font-medium uppercase tracking-wider">
              Tagihan Simpanan Pokok Awal
            </div>
            <div className="text-2xl sm:text-3xl font-extrabold text-amber-300 mt-1">
              Rp 100.000
            </div>
            <div className="text-[10px] text-emerald-200 mt-0.5">
              Target Total SP: Rp 1.000.000
            </div>
          </div>
        </div>
      </div>

      {/* Ticket Card */}
      <div className="bg-white rounded-3xl border border-[#DCE3DE] shadow-sm overflow-hidden">
        <div className="p-6 sm:p-8 bg-[#F8FAF7] border-b border-[#DCE3DE] flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
          <div>
            <div className="text-xs font-semibold text-[#526158] uppercase tracking-wider">
              Nomor Registrasi Permanen Anda
            </div>
            <div className="flex items-center gap-3 mt-1.5">
              <span className="font-mono text-2xl sm:text-3xl font-black text-[#09845D] tracking-wider">
                {nomorRegistrasi}
              </span>
              <button
                type="button"
                onClick={handleCopy}
                className="px-3 py-1 text-xs font-semibold rounded-lg bg-emerald-100 text-emerald-800 hover:bg-emerald-200 transition-colors"
              >
                {copied ? 'Tersalin!' : 'Salin Nomor'}
              </button>
            </div>
          </div>

          <Badge variant={isMenungguVerifikasi ? 'neutral' : 'warning'} size="md">
            {isMenungguVerifikasi ? 'Menunggu Verifikasi Berkas' : 'Menunggu Setoran SP Awal'}
          </Badge>
        </div>

        {/* Member Data Summary */}
        <div className="p-6 sm:p-8 grid grid-cols-1 sm:grid-cols-3 gap-4 border-b border-[#DCE3DE] text-xs">
          <div>
            <span className="text-[#7A857F] block">Nama Calon Anggota:</span>
            <span className="font-bold text-[#17211C] text-sm">{namaLengkap}</span>
          </div>
          <div>
            <span className="text-[#7A857F] block">NIK:</span>
            <span className="font-mono font-medium text-[#17211C]">{nik || '-'}</span>
          </div>
          <div>
            <span className="text-[#7A857F] block">Kontak / Telepon:</span>
            <span className="text-[#17211C]">{phone || email || '-'}</span>
          </div>
        </div>

        {/* Payment Methods Instruction */}
        <div className="p-6 sm:p-8 space-y-6">
          {/* Locked status banner if waiting for secretary verification */}
          {isMenungguVerifikasi && (
            <div className="p-5 rounded-2xl bg-amber-50/85 border border-amber-200 text-amber-900 text-xs space-y-2.5">
              <div className="flex items-center gap-2 font-bold text-sm text-amber-950">
                <span className="flex h-6 w-6 items-center justify-center rounded-lg bg-amber-200 text-amber-900 shrink-0">
                  <Lock className="w-3.5 h-3.5" />
                </span>
                <span>Formulir Pembayaran Dinonaktifkan (Menunggu Verifikasi Sekretaris)</span>
              </div>
              <p className="leading-relaxed text-amber-800 pl-8">
                Data pendaftaran dan foto e-KTP Anda sedang dalam proses verifikasi oleh Sekretaris / Ketua Koperasi. Pembayaran Simpanan Pokok awal secara tunai di kantor koperasi baru dapat diproses setelah status Anda berubah menjadi <strong>Menunggu SP</strong>.
              </p>
            </div>
          )}

          <div className="flex items-center justify-between">
            <h2 className="text-base sm:text-lg font-bold text-[#17211C] flex items-center gap-2">
              <span className="w-3 h-3 rounded-full bg-[#09A46E]" />
              Pembayaran Tunai di Kantor Koperasi (Rp 100.000) {isMenungguVerifikasi && <span className="text-xs font-normal text-amber-700 font-semibold">(Menunggu Verifikasi)</span>}
            </h2>
          </div>

          {/* TUNAI DI KANTOR */}
          <div className="p-6 sm:p-8 rounded-2xl bg-amber-50/70 border border-amber-200 space-y-4">
              {isMenungguVerifikasi && (
                <div className="p-3.5 bg-amber-100/90 rounded-xl border border-amber-300 text-xs font-semibold text-amber-900 flex items-center gap-2">
                  <AlertTriangle className="w-4 h-4 text-amber-700 shrink-0" />
                  <span>Setoran tunai di kantor baru dapat diproses oleh kasir/bendahara setelah berkas pendaftaran diverifikasi oleh Sekretaris.</span>
                </div>
              )}
              <div className="flex items-start gap-3">
                <div className="w-10 h-10 rounded-xl bg-amber-600 text-white flex items-center justify-center shrink-0">
                  <IconBuilding size={20} />
                </div>
                <div>
                  <h3 className="font-bold text-sm sm:text-base text-amber-900">
                    Setor Tunai Langsung ke Kantor Koperasi
                  </h3>
                  <p className="text-xs text-amber-800/90 mt-1 leading-relaxed">
                    Anda dapat datang langsung ke kantor koperasi kami pada jam kerja operasional untuk melakukan pembayaran tunai.
                  </p>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 pt-2 text-xs">
                <div className="p-3 bg-white/80 rounded-xl border border-amber-200">
                  <span className="font-semibold text-amber-900 block">Langkah 1:</span>
                  <span className="text-[#526158]">Kunjungi kantor koperasi kami di {COOPERATIVE_INFO.ADDRESS}.</span>
                </div>
                <div className="p-3 bg-white/80 rounded-xl border border-amber-200">
                  <span className="font-semibold text-amber-900 block">Langkah 2:</span>
                  <span className="text-[#526158]">Tunjukkan Nomor Registrasi <strong>{nomorRegistrasi}</strong> dan e-KTP ke Kasir/Bendahara.</span>
                </div>
                <div className="p-3 bg-white/80 rounded-xl border border-amber-200">
                  <span className="font-semibold text-amber-900 block">Langkah 3:</span>
                  <span className="text-[#526158]">Serahkan Rp 100.000 tunai. Kasir akan mengeklik "Terima & Aktifkan" dan akun Anda langsung aktif seketika!</span>
                </div>
              </div>
          </div>
        </div>

        {/* Leveling Notice Box */}
        <div className="p-6 bg-[#F8FAF7] border-t border-[#DCE3DE] text-xs text-[#526158] flex items-start gap-3">
          <IconAlertCircle size={18} className="text-[#09A46E] shrink-0 mt-0.5" />
          <div className="leading-relaxed">
            <strong>Aturan Leveling Koperasi:</strong> Fitur dan hak anggota diatur berdasar akumulasi Simpanan Pokok (SP):
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-2 mt-2">
              <div className="p-2 rounded-lg bg-white border border-[#DCE3DE]">
                <strong className="text-amber-800 block">Level 1 (SP ≥ Rp 100.000)</strong>
                Akun resmi aktif, simpanan wajib terbuka, pinjaman terkunci.
              </div>
              <div className="p-2 rounded-lg bg-white border border-[#DCE3DE]">
                <strong className="text-emerald-800 block">Level 2 (SP ≥ Rp 500.000)</strong>
                Pengajuan pinjaman terbuka untuk modal produktif.
              </div>
              <div className="p-2 rounded-lg bg-white border border-[#DCE3DE]">
                <strong className="text-teal-800 block">Level 3 (SP = Rp 1.000.000)</strong>
                Kewajiban SP lunas, plafon maksimal dan hak penuh SHU.
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

