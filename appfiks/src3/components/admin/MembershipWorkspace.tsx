import { useMemo, useState, type FormEvent } from 'react'
import { useNavigate, useParams } from 'react-router-dom'
import { CirclePlus, FileText, Pencil, UserCheck, Wallet } from 'lucide-react'
import { Modal } from '@/components/ui/Modal'
import { useAuth } from '@/context/AuthContext'
import { useApp } from '@/context/AppContext'
import { useAppDispatch } from '@/store/hooks'
import { cooperativeActions } from '@/store/slices/cooperativeSlice'
import type { AuditLog, Member, MemberStatus } from '@/types'
import { COOPERATIVE_RULES } from '@/config/constants/rules'
import { formatRupiah } from '@/services/accountingCalculations'
import { EmptyTableRow, MetricCard, SectionCard, StatusPill, WorkspaceHeader, tableCellClass, tableHeadClass } from './WorkspaceUI'

export type MembershipView = 'applicants' | 'active' | 'verification' | 'detail' | 'documents' | 'history'
const inputClass = 'w-full rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-sm text-[#17211C] outline-none transition focus:border-emerald-600 focus:ring-2 focus:ring-emerald-100'
const primaryButton = 'inline-flex items-center justify-center gap-2 rounded-xl bg-emerald-800 px-4 py-2.5 text-xs font-bold text-white transition hover:bg-emerald-900 disabled:cursor-not-allowed disabled:opacity-50'
const secondaryButton = 'inline-flex items-center justify-center gap-2 rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs font-bold text-[#37453C] transition hover:bg-[#F8FAF7]'
const statusLabels: Record<MemberStatus, string> = { PENDING_VERIFICATION: 'Menunggu verifikasi', PAYMENT_PENDING: 'Menunggu simpanan pokok', ACTIVE: 'Aktif', INACTIVE: 'Nonaktif' }

function MemberForm({ value, onSave, onCancel }: { value?: Member; onSave: (member: Omit<Member, 'id' | 'memberNumber' | 'status' | 'registrationDate' | 'simpananPokokPaid'>) => void; onCancel: () => void }) {
  const [fullName, setFullName] = useState(value?.fullName ?? '')
  const [nik, setNik] = useState(value?.nik ?? '')
  const [email, setEmail] = useState(value?.email ?? '')
  const [phone, setPhone] = useState(value?.phone ?? '')
  const [address, setAddress] = useState(value?.address ?? '')
  const [occupation, setOccupation] = useState(value?.occupation ?? '')
  const [birthPlace, setBirthPlace] = useState(value?.birthPlace ?? '')
  const [birthDate, setBirthDate] = useState(value?.birthDate ?? '')
  const [error, setError] = useState('')
  const submit = (event: FormEvent) => {
    event.preventDefault()
    if (!fullName.trim() || !/^\d{16}$/.test(nik) || !/^\S+@\S+\.\S+$/.test(email) || !phone.trim() || !address.trim() || !occupation.trim() || !birthPlace.trim() || !birthDate) {
      setError('Lengkapi seluruh biodata dan pastikan NIK terdiri dari 16 digit serta email valid.')
      return
    }
    onSave({
      userId: value?.userId ?? `USR-CALON-${Date.now()}`,
      fullName: fullName.trim(), nik, email: email.trim().toLowerCase(), phone: phone.trim(), address: address.trim(), occupation: occupation.trim(), birthPlace: birthPlace.trim(), birthDate,
      ...(value?.verifiedAt ? { verifiedAt: value.verifiedAt } : {}), ...(value?.verifiedBy ? { verifiedBy: value.verifiedBy } : {}),
      ...(value?.activatedAt ? { activatedAt: value.activatedAt } : {}), ...(value?.simpananPokokPaidAt ? { simpananPokokPaidAt: value.simpananPokokPaidAt } : {}), ...(value?.simpananPokokReceiptNumber ? { simpananPokokReceiptNumber: value.simpananPokokReceiptNumber } : {}),
    })
  }
  return <form onSubmit={submit} className="space-y-4">
    <div className="grid gap-4 sm:grid-cols-2">
      <label className="block text-xs font-semibold text-[#526158] sm:col-span-2">Nama lengkap<input className={`${inputClass} mt-1.5`} value={fullName} onChange={(e) => setFullName(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">NIK (16 digit)<input className={`${inputClass} mt-1.5`} inputMode="numeric" maxLength={16} value={nik} onChange={(e) => setNik(e.target.value.replace(/\D/g, ''))} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Email<input type="email" className={`${inputClass} mt-1.5`} value={email} onChange={(e) => setEmail(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Nomor telepon<input className={`${inputClass} mt-1.5`} value={phone} onChange={(e) => setPhone(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Pekerjaan<input className={`${inputClass} mt-1.5`} value={occupation} onChange={(e) => setOccupation(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Tempat lahir<input className={`${inputClass} mt-1.5`} value={birthPlace} onChange={(e) => setBirthPlace(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158]">Tanggal lahir<input type="date" className={`${inputClass} mt-1.5`} value={birthDate} onChange={(e) => setBirthDate(e.target.value)} required /></label>
      <label className="block text-xs font-semibold text-[#526158] sm:col-span-2">Alamat<textarea className={`${inputClass} mt-1.5 min-h-20 resize-y`} value={address} onChange={(e) => setAddress(e.target.value)} required /></label>
    </div>
    {error && <p role="alert" className="rounded-lg bg-red-50 px-3 py-2 text-xs text-red-700">{error}</p>}
    <div className="flex justify-end gap-2 border-t border-[#E8EDE8] pt-4"><button type="button" className={secondaryButton} onClick={onCancel}>Batal</button><button type="submit" className={primaryButton}>{value ? 'Simpan perubahan' : 'Daftarkan calon anggota'}</button></div>
  </form>
}

export default function MembershipWorkspace({ view }: { view: MembershipView }) {
  const dispatch = useAppDispatch()
  const { members, savings, auditLogs, registerNewMember, verifyMemberPhysical, paySimpananPokok, getMemberSavingsSummary } = useApp()
  const { user } = useAuth()
  const params = useParams<{ id: string }>()
  const navigate = useNavigate()
  const [modalOpen, setModalOpen] = useState(false)
  const [editingMember, setEditingMember] = useState<Member | undefined>()
  const [search, setSearch] = useState('')
  const [message, setMessage] = useState('')
  const canManage = user?.role === 'ketua' || user?.role === 'sekretaris'
  const canReceivePayment = user?.role === 'ketua' || user?.role === 'bendahara'
  const member = params.id ? members.find((item) => item.id === params.id || item.memberNumber === params.id) : undefined
  const filteredMembers = useMemo(() => members.filter((item) => {
    const selected = view === 'active' ? item.status === 'ACTIVE' : view === 'applicants' ? item.status !== 'ACTIVE' : view === 'verification' ? ['PENDING_VERIFICATION', 'PAYMENT_PENDING'].includes(item.status) : true
    const matches = `${item.fullName} ${item.memberNumber} ${item.nik} ${item.email} ${item.status}`.toLowerCase().includes(search.toLowerCase())
    return selected && matches
  }), [members, search, view])
  const closeModal = () => { setModalOpen(false); setEditingMember(undefined) }

  const saveMember = (data: Omit<Member, 'id' | 'memberNumber' | 'status' | 'registrationDate' | 'simpananPokokPaid'>) => {
    if (editingMember) {
      const updated: Member = { ...editingMember, ...data }
      const audit: AuditLog = { id: `AUD-MEM-${Date.now()}`, timestamp: new Date().toISOString().replace('T', ' ').slice(0, 19), userName: user?.name ?? 'Pengguna', userRole: user?.role ?? 'sekretaris', action: 'UPDATE', module: 'ANGGOTA', entityId: editingMember.id, description: `Biodata anggota ${editingMember.fullName} diperbarui.` }
      dispatch(cooperativeActions.memberUpdated({ member: updated, audit }))
      setMessage(`Biodata ${updated.fullName} berhasil diperbarui.`)
    } else {
      registerNewMember(data)
      setMessage('Pendaftaran calon anggota berhasil dicatat dan menunggu verifikasi fisik.')
    }
    closeModal()
  }
  const verify = (target: Member) => { verifyMemberPhysical(target.id); setMessage(`${target.fullName}: verifikasi berkas selesai, menunggu simpanan pokok ${formatRupiah(COOPERATIVE_RULES.BASIC_SAVINGS)}.`) }
  const receiveBasicSavings = (target: Member) => { paySimpananPokok(target.id); setMessage(`${target.fullName}: proses penerimaan simpanan pokok telah diproses. Status anggota diperbarui jika pembayaran valid.`) }

  const title = view === 'applicants' ? 'Calon Anggota' : view === 'active' ? 'Anggota Aktif' : view === 'verification' ? 'Verifikasi Keanggotaan' : view === 'documents' ? 'Dokumen Keanggotaan' : view === 'history' ? 'Riwayat Status Anggota' : 'Detail Anggota'
  const selectedHistory = member ? auditLogs.filter((log) => log.entityId === member.id || log.description.toLowerCase().includes(member.fullName.toLowerCase())).sort((a, b) => b.timestamp.localeCompare(a.timestamp)) : []

  if (view === 'detail' || view === 'documents' || view === 'history') {
    if (!member) return <div className="space-y-4"><WorkspaceHeader title={title} description="Data anggota tidak ditemukan." actions={<button className={secondaryButton} onClick={() => navigate('/admin/keanggotaan/anggota-aktif')}>Kembali ke daftar</button>} /></div>
    const summary = getMemberSavingsSummary(member.id)
    if (view === 'documents') return <div className="space-y-5"><WorkspaceHeader title={`Dokumen · ${member.fullName}`} description="Pemeriksaan administrasi dan persyaratan dokumen anggota." actions={<button className={secondaryButton} onClick={() => navigate(`/admin/keanggotaan/${member.id}`)}>Kembali ke detail</button>} /><SectionCard title="Daftar pemeriksaan dokumen" description="Sistem saat ini mencatat hasil pemeriksaan fisik; unggahan berkas memerlukan storage/API dokumen. Gunakan daftar ini sebagai checklist administrasi, bukan bukti file digital."><div className="space-y-3 p-4">{[{ name: 'Identitas diri (NIK/KTP)', detail: `NIK tercatat: ${member.nik}`, done: Boolean(member.nik) }, { name: 'Biodata anggota', detail: `${member.fullName} · ${member.birthPlace}, ${member.birthDate}`, done: Boolean(member.address && member.phone) }, { name: 'Verifikasi fisik berkas', detail: member.verifiedAt ? `Diverifikasi ${member.verifiedAt} oleh ${member.verifiedBy ?? 'petugas'}` : 'Belum selesai diperiksa di kantor', done: Boolean(member.verifiedAt) }, { name: 'Bukti simpanan pokok', detail: member.simpananPokokReceiptNumber ?? 'Belum ada nomor kuitansi', done: member.simpananPokokPaid }].map((item) => <div key={item.name} className="flex items-start gap-3 rounded-xl border border-[#E8EDE8] p-4"><span className={`mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center rounded-full text-[10px] font-bold ${item.done ? 'bg-emerald-100 text-emerald-800' : 'bg-amber-100 text-amber-800'}`}>{item.done ? '✓' : '!'}</span><span className="min-w-0"><span className="block text-xs font-bold text-[#17211C]">{item.name}</span><span className="mt-1 block text-xs text-[#7A857F]">{item.detail}</span></span><StatusPill status={item.done ? 'COMPLETE' : 'PENDING'} /></div>)}</div></SectionCard></div>
    if (view === 'history') return <div className="space-y-5"><WorkspaceHeader title={`Riwayat · ${member.fullName}`} description="Jejak aktivitas keanggotaan yang dicatat melalui service koperasi." actions={<button className={secondaryButton} onClick={() => navigate(`/admin/keanggotaan/${member.id}`)}>Kembali ke detail</button>} /><SectionCard title="Riwayat aktivitas" description={`${selectedHistory.length} catatan ditemukan`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Waktu</th><th className={tableHeadClass}>Aktivitas</th><th className={tableHeadClass}>Pengguna</th><th className={tableHeadClass}>Role</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{selectedHistory.map((log) => <tr key={log.id}><td className={`${tableCellClass} whitespace-nowrap`}>{log.timestamp}</td><td className={tableCellClass}>{log.description}</td><td className={tableCellClass}>{log.userName}</td><td className={tableCellClass}>{log.userRole}</td></tr>)}{selectedHistory.length === 0 && <EmptyTableRow columns={4} label="Belum ada riwayat transaksi untuk anggota ini." />}</tbody></table></div></SectionCard></div>
    return <div className="space-y-5"><WorkspaceHeader title={member.fullName} description={`${member.memberNumber} · ${statusLabels[member.status]}`} actions={<><button className={secondaryButton} onClick={() => navigate(`/admin/keanggotaan/${member.id}/dokumen`)}><FileText size={14} /> Dokumen</button><button className={secondaryButton} onClick={() => navigate(`/admin/keanggotaan/${member.id}/riwayat-status`)}>Riwayat status</button>{canManage && <button className={primaryButton} onClick={() => { setEditingMember(member); setModalOpen(true) }}><Pencil size={14} /> Ubah biodata</button>}</>} /><div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4"><MetricCard label="Status" value={statusLabels[member.status]} note={`Terdaftar ${member.registrationDate}`} tone={member.status === 'ACTIVE' ? 'green' : 'amber'} /><MetricCard label="Simpanan pokok" value={formatRupiah(summary.pokok)} note={member.simpananPokokPaid ? 'Sudah dibayar' : 'Belum dibayar'} /><MetricCard label="Simpanan wajib" value={formatRupiah(summary.wajib)} note={`${savings.filter((item) => item.memberId === member.id && item.type === 'WAJIB').length} transaksi`} tone="blue" /><MetricCard label="Total simpanan" value={formatRupiah(summary.total)} note="Berdasarkan transaksi tersimpan" /></div><SectionCard title="Biodata anggota" description="Rincian data identitas anggota/calon anggota."><dl className="grid gap-4 p-4 sm:grid-cols-2 lg:grid-cols-3">{[['NIK', member.nik], ['Email', member.email], ['Nomor telepon', member.phone], ['Tempat/tanggal lahir', `${member.birthPlace}, ${member.birthDate}`], ['Pekerjaan', member.occupation], ['Alamat', member.address], ['Diverifikasi pada', member.verifiedAt ?? 'Belum diverifikasi'], ['Diverifikasi oleh', member.verifiedBy ?? '—'], ['Tanggal aktif', member.activatedAt ?? 'Belum aktif']].map(([label, value]) => <div key={label}><dt className="text-[10px] font-semibold uppercase tracking-wide text-[#7A857F]">{label}</dt><dd className="mt-1 text-sm font-semibold text-[#17211C]">{value}</dd></div>)}</dl></SectionCard><SectionCard title="Riwayat simpanan" description="Transaksi simpanan yang terhubung ke anggota."><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Tanggal</th><th className={tableHeadClass}>Referensi</th><th className={tableHeadClass}>Jenis</th><th className={`${tableHeadClass} text-right`}>Nominal</th><th className={tableHeadClass}>Pencatat</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{savings.filter((item) => item.memberId === member.id).map((item) => <tr key={item.id}><td className={`${tableCellClass} whitespace-nowrap`}>{item.transactionDate}</td><td className={`${tableCellClass} font-mono`}>{item.referenceNumber}</td><td className={tableCellClass}>{item.type === 'POKOK' ? 'Simpanan pokok' : 'Simpanan wajib'}</td><td className={`${tableCellClass} text-right`}>{formatRupiah(item.amount)}</td><td className={tableCellClass}>{item.recordedBy}</td></tr>)}{savings.filter((item) => item.memberId === member.id).length === 0 && <EmptyTableRow columns={5} />}</tbody></table></div></SectionCard><Modal isOpen={modalOpen} onClose={closeModal} title="Ubah biodata anggota" subtitle="Perubahan dicatat dalam riwayat audit." maxWidth="xl"><MemberForm value={editingMember} onSave={saveMember} onCancel={closeModal} /></Modal></div>
  }

  const stats = { all: members.length, active: members.filter((item) => item.status === 'ACTIVE').length, verifying: members.filter((item) => item.status === 'PENDING_VERIFICATION').length, payment: members.filter((item) => item.status === 'PAYMENT_PENDING').length }
  const description = view === 'applicants' ? 'Kelola calon anggota sejak pendaftaran online hingga pemeriksaan berkas fisik.' : view === 'active' ? 'Data anggota aktif yang telah melewati verifikasi dan membayar simpanan pokok.' : 'Proses verifikasi fisik dan aktivasi anggota dilakukan bertahap.'
  return <div className="space-y-5"><WorkspaceHeader title={title} description={description} actions={<><input className="rounded-xl border border-[#DCE3DE] bg-white px-3 py-2.5 text-xs" value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Cari nama, nomor, NIK" />{canManage && view !== 'active' && <button className={primaryButton} onClick={() => { setEditingMember(undefined); setModalOpen(true) }}><CirclePlus size={14} /> Pendaftaran baru</button>}</>} />{message && <div role="status" className="rounded-xl bg-emerald-50 px-4 py-3 text-xs text-emerald-800">{message}</div>}<div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4"><MetricCard label="Total anggota" value={String(stats.all)} note="Termasuk calon anggota" /><MetricCard label="Anggota aktif" value={String(stats.active)} note="Sudah membayar simpanan pokok" tone="green" /><MetricCard label="Menunggu verifikasi" value={String(stats.verifying)} note="Dokumen fisik perlu diperiksa" tone="amber" /><MetricCard label="Menunggu simpanan pokok" value={String(stats.payment)} note={formatRupiah(COOPERATIVE_RULES.BASIC_SAVINGS)} tone="blue" /></div><SectionCard title={view === 'verification' ? 'Antrean verifikasi dan aktivasi' : view === 'active' ? 'Daftar anggota aktif' : 'Daftar calon anggota'} description={`${filteredMembers.length} data ditemukan`}><div className="overflow-x-auto"><table className="w-full"><thead className="bg-[#F8FAF7]"><tr><th className={tableHeadClass}>Anggota</th><th className={tableHeadClass}>Kontak</th><th className={tableHeadClass}>Tanggal daftar</th><th className={tableHeadClass}>Status</th><th className={tableHeadClass}>Aksi</th></tr></thead><tbody className="divide-y divide-[#E8EDE8]">{filteredMembers.map((item) => <tr key={item.id}><td className={tableCellClass}><span className="block font-bold text-[#17211C]">{item.fullName}</span><span className="mt-1 block text-[10px] font-mono text-[#7A857F]">{item.memberNumber} · {item.id}</span></td><td className={tableCellClass}><span className="block">{item.phone}</span><span className="mt-1 block text-[10px] text-[#7A857F]">{item.email}</span></td><td className={`${tableCellClass} whitespace-nowrap`}>{item.registrationDate}</td><td className={tableCellClass}><StatusPill status={item.status} /></td><td className={tableCellClass}><div className="flex flex-wrap gap-1">{<button className="rounded-lg border border-[#DCE3DE] px-2.5 py-1.5 text-[10px] font-bold hover:bg-[#F8FAF7]" onClick={() => navigate(`/admin/keanggotaan/${item.id}`)}>Detail</button>}{canManage && item.status === 'PENDING_VERIFICATION' && <button className="rounded-lg border border-emerald-200 bg-emerald-50 px-2.5 py-1.5 text-[10px] font-bold text-emerald-800" onClick={() => verify(item)}><UserCheck size={12} className="mr-1 inline" />Verifikasi fisik</button>}{canReceivePayment && item.status === 'PAYMENT_PENDING' && <button className="rounded-lg bg-emerald-800 px-2.5 py-1.5 text-[10px] font-bold text-white" onClick={() => receiveBasicSavings(item)}><Wallet size={12} className="mr-1 inline" />Terima simpanan pokok</button>}</div></td></tr>)}{filteredMembers.length === 0 && <EmptyTableRow columns={5} />}</tbody></table></div></SectionCard><Modal isOpen={modalOpen} onClose={closeModal} title={editingMember ? 'Ubah biodata' : 'Pendaftaran calon anggota'} subtitle={editingMember ? 'Perbarui biodata administratif anggota.' : 'Pendaftaran masuk ke antrean verifikasi berkas fisik.'} maxWidth="xl"><MemberForm value={editingMember} onSave={saveMember} onCancel={closeModal} /></Modal></div>
}
